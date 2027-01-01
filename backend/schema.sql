-- Tables are added in the phase that uses them. This file runs on every start, so every
-- statement must be safe to run again.
CREATE TABLE IF NOT EXISTS users (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email       TEXT NOT NULL UNIQUE,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS sessions (
    token       TEXT PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at  TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS books (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title       TEXT NOT NULL,
    file_path   TEXT NOT NULL DEFAULT '',
    file_hash   TEXT NOT NULL,
    status      TEXT NOT NULL DEFAULT 'parsing',   -- parsing | ready | error
    error       TEXT,                              -- ponytail: lives here until a jobs table is needed
    page_count  INT,
    last_page   INT NOT NULL DEFAULT 1,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (user_id, file_hash)
);

CREATE TABLE IF NOT EXISTS pages (
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    page_no     INT NOT NULL,
    text_md     TEXT NOT NULL,
    PRIMARY KEY (book_id, page_no)
);

CREATE TABLE IF NOT EXISTS page_cards (
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    page_no     INT NOT NULL,
    level       TEXT NOT NULL,
    card_json   JSONB NOT NULL,
    model       TEXT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (book_id, page_no, level)
);

-- Phase 2 ---------------------------------------------------------------

-- pending | indexing | ready | error. The book can be read while this is not ready; only chat waits.
ALTER TABLE books ADD COLUMN IF NOT EXISTS index_status TEXT NOT NULL DEFAULT 'pending';

-- The hard-words list on page cards was removed, and with it the concept view that was built from it.
DROP VIEW IF EXISTS concepts;

CREATE TABLE IF NOT EXISTS chats (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    title       TEXT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS messages (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    chat_id       BIGINT NOT NULL REFERENCES chats(id) ON DELETE CASCADE,
    role          TEXT NOT NULL,              -- user | assistant
    text          TEXT NOT NULL,
    page_no       INT NOT NULL,               -- the page the reader was on
    source_pages  INT[] NOT NULL DEFAULT '{}',-- pages the answer used
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Phase 3 ---------------------------------------------------------------

-- Skills a page needs, tagged once by the small model. NULL = not tagged yet.
ALTER TABLE pages ADD COLUMN IF NOT EXISTS skills TEXT[];

-- The profile belongs to the user, not to a book. No row for a skill = the default level.
CREATE TABLE IF NOT EXISTS reader_skills (
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    skill       TEXT NOT NULL,
    level       TEXT NOT NULL,     -- beginner | learning | comfortable
    source      TEXT NOT NULL,     -- inferred (the tool guessed) | stated (the reader said it)
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (user_id, skill)
);

-- Every change, never overwritten.
CREATE TABLE IF NOT EXISTS skill_history (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    skill       TEXT NOT NULL,
    old_level   TEXT NOT NULL,
    new_level   TEXT NOT NULL,
    source      TEXT NOT NULL,
    changed_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS skill_evidence (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    skill       TEXT NOT NULL,
    signal      TEXT NOT NULL,     -- difficulty | comfort | declined (the reader said "not yet")
    book_id     BIGINT REFERENCES books(id) ON DELETE CASCADE,
    page_no     INT,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- One page gives one signal of each kind per skill, however often a button is clicked.
CREATE UNIQUE INDEX IF NOT EXISTS skill_evidence_once
    ON skill_evidence (user_id, skill, signal, book_id, page_no);

-- Phase 4 ---------------------------------------------------------------

-- Saved results of Simplify / Explain / Define on selected text. The same selection is never sent twice.
CREATE TABLE IF NOT EXISTS text_notes (
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    page_no     INT NOT NULL,
    level       TEXT NOT NULL,
    action      TEXT NOT NULL,     -- simplify | explain | define
    text_hash   TEXT NOT NULL,     -- sha256 of the selected text
    result      TEXT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (book_id, page_no, level, action, text_hash)
);

-- The 2-question check of a page. Made once, when the reader first asks for it.
CREATE TABLE IF NOT EXISTS page_checks (
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    page_no     INT NOT NULL,
    check_json  JSONB NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (book_id, page_no)
);

-- Phase 5 ---------------------------------------------------------------

-- Magic links. Only a hash of the token is saved, and a link works once.
CREATE TABLE IF NOT EXISTS login_tokens (
    token_hash  TEXT PRIMARY KEY,
    email       TEXT NOT NULL,
    expires_at  TIMESTAMPTZ NOT NULL
);

-- Files are now named by a storage key, not by a path on one machine.
UPDATE books SET file_path = 'users/' || user_id || '/books/' || id || '/original.pdf'
WHERE file_path <> '' AND file_path NOT LIKE 'users/%';

-- Deleting a book must not delete what the tool learned about the reader from it.
ALTER TABLE skill_evidence DROP CONSTRAINT IF EXISTS skill_evidence_book_id_fkey;
ALTER TABLE skill_evidence ADD CONSTRAINT skill_evidence_book_id_fkey
    FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE SET NULL;

-- Chapter guide ---------------------------------------------------------

-- A whole chapter (or section) in one guide. One per page range, made when the reader asks.
CREATE TABLE IF NOT EXISTS chapter_guides (
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    start_page  INT NOT NULL,
    end_page    INT NOT NULL,
    level       TEXT NOT NULL,     -- the reader's level when it was made
    guide_json  JSONB NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (book_id, start_page, end_page)
);

-- Highlights ------------------------------------------------------------

-- Text the reader marked on a page. rects: [[left, top, width, height], ...] as parts of the page
-- size (0 to 1), so they fit at any zoom.
CREATE TABLE IF NOT EXISTS highlights (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    book_id     BIGINT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    page_no     INT NOT NULL,
    color       TEXT NOT NULL,     -- yellow | green | pink | blue
    text        TEXT NOT NULL,
    rects       JSONB NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS highlights_book ON highlights (book_id, page_no);

-- A chat started from a chapter guide stays about those pages. NULL: a normal chat.
ALTER TABLE chats ADD COLUMN IF NOT EXISTS start_page INT;
ALTER TABLE chats ADD COLUMN IF NOT EXISTS end_page INT;

-- book | paper. A paper gets fuller page summaries: every claim and number, and what to question.
ALTER TABLE books ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'book';

-- Accounts ----------------------------------------------------------------

ALTER TABLE users ADD COLUMN IF NOT EXISTS name TEXT NOT NULL DEFAULT '';
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_hash TEXT;          -- scrypt; NULL: signs in by link or Google
ALTER TABLE users ADD COLUMN IF NOT EXISTS email_verified BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE users ADD COLUMN IF NOT EXISTS role TEXT NOT NULL DEFAULT 'user';  -- owner | admin | user
ALTER TABLE users ADD COLUMN IF NOT EXISTS disabled BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE users ADD COLUMN IF NOT EXISTS google_sub TEXT UNIQUE;
-- Accounts from before passwords signed in with an email link, which already proved the email.
UPDATE users SET email_verified = true
WHERE NOT email_verified AND password_hash IS NULL AND google_sub IS NULL;

ALTER TABLE sessions ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT now();
ALTER TABLE sessions ADD COLUMN IF NOT EXISTS user_agent TEXT NOT NULL DEFAULT '';
ALTER TABLE login_tokens ADD COLUMN IF NOT EXISTS purpose TEXT NOT NULL DEFAULT 'login';  -- login | verify | reset

-- How each reader reaches Claude. No row: the owner uses Claude Code on this machine, others must connect.
CREATE TABLE IF NOT EXISTS llm_connections (
    user_id     BIGINT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    provider    TEXT NOT NULL,     -- api | claude_code
    api_key_enc TEXT,              -- the reader's Anthropic API key, encrypted with APP_SECRET
    key_hint    TEXT,              -- the last 4 characters, to show which key is saved
    updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS usage_log (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    feature     TEXT NOT NULL,
    model       TEXT NOT NULL,
    tokens_in   INT NOT NULL,
    tokens_out  INT NOT NULL,
    ms          INT NOT NULL,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Highlights saved inside a PDF by another tool are moved into the highlights table once. See import_pdf_highlights.
ALTER TABLE books ADD COLUMN IF NOT EXISTS pdf_highlights_taken BOOLEAN NOT NULL DEFAULT false;
-- Goes up when the app changes a book's file, so browsers fetch the new one instead of a saved copy.
ALTER TABLE books ADD COLUMN IF NOT EXISTS file_version INT NOT NULL DEFAULT 0;

-- When the reader last opened the book. The home page sorts by it and shows "2 days ago".
ALTER TABLE books ADD COLUMN IF NOT EXISTS last_opened_at TIMESTAMPTZ;
-- Books read before this column existed: their latest activity is the best guess of when they were last opened.
UPDATE books b SET last_opened_at = coalesce(greatest(
    (SELECT max(created_at) FROM page_cards WHERE book_id = b.id),
    (SELECT max(m.created_at) FROM messages m JOIN chats c ON c.id = m.chat_id WHERE c.book_id = b.id),
    (SELECT max(created_at) FROM highlights WHERE book_id = b.id)), b.created_at)
WHERE last_opened_at IS NULL AND last_page > 1;

-- A chat from a chapter guide belongs to one key idea (its title) and is shown folded under it. NULL: the whole chapter.
ALTER TABLE chats ADD COLUMN IF NOT EXISTS anchor TEXT;

-- How many pictures the reader attached to this question. They are files under the book: chat/<message id>-<n>.
ALTER TABLE messages ADD COLUMN IF NOT EXISTS images INT NOT NULL DEFAULT 0;
