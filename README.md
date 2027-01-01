<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/logo-dark.svg">
    <img src="docs/readme/logo-light.svg" width="640" alt="Reading Companion">
  </picture>
</p>

<h3 align="center">A patient tutor beside every page of your PDF books and research papers.</h3>

<p align="center">
  <img src="https://img.shields.io/badge/Claude-Sonnet%20%C2%B7%20Haiku-d97757" alt="Claude">
  <img src="https://img.shields.io/badge/Python-3.12-3776ab?logo=python&logoColor=white" alt="Python 3.12">
  <img src="https://img.shields.io/badge/FastAPI-backend-009688?logo=fastapi&logoColor=white" alt="FastAPI">
  <img src="https://img.shields.io/badge/React-19-61dafb?logo=react&logoColor=black" alt="React 19">
  <img src="https://img.shields.io/badge/Postgres-17-4169e1?logo=postgresql&logoColor=white" alt="Postgres 17">
  <img src="https://img.shields.io/badge/Qdrant-hybrid%20search-dc244c" alt="Qdrant">
  <img src="https://img.shields.io/badge/Docker-ready-2496ed?logo=docker&logoColor=white" alt="Docker">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green" alt="License: MIT"></a>
</p>

<p align="center"><strong>
  <a href="#quick-start">Quick start</a> &nbsp;·&nbsp;
  <a href="#what-it-does">Features</a> &nbsp;·&nbsp;
  <a href="#how-it-works">How it works</a> &nbsp;·&nbsp;
  <a href="#connect-claude">Connect Claude</a> &nbsp;·&nbsp;
  <a href="#run-on-a-server">Run on a server</a> &nbsp;·&nbsp;
  <a href="#settings">Settings</a> &nbsp;·&nbsp;
  <a href="#troubleshooting">Help</a>
</strong></p>

**Reading Companion** opens a PDF on the left and a tutor on the right. Each page is explained in short, plain
sentences before you read it. Formulas are drawn and explained with a small example. Words you select can be
simplified or defined. A whole chapter, or a whole research paper, can be turned into a guide that lists every
page, so nothing important is skipped.

It remembers the book and the reader. Chat answers come from the book itself, with links to the pages they used,
and use your highlights and earlier questions as context. Explanations get simpler or more direct as the tool
learns which topics you already know. It was built for readers whose first language is not English and who lose
focus on long, dense text.

<p align="center">
  <img src="docs/readme/screenshot.png" width="900" alt="A page explained in simple words, with the formula drawn and a highlighted line">
</p>
<p align="center"><sub>A page explained before you read it: three short points, the formula drawn and explained, and a highlighted line. (Demo book written for this picture.)</sub></p>

## What it does

**While you read a page**

- **Page summary:** the page in three short points, plus every formula drawn with KaTeX and explained at your level. Press **Explain now**, or turn on **Auto read** to explain each page you open.
- **Pictures and diagrams:** pages with a figure are sent to Claude as an image too, so charts, tables and diagrams get explained.
- **Selected text:** select any words for **Simplify**, **Explain** or **Define**, or highlight them in four colours.
- **Check myself:** two quick questions about the page, with the reason for the right answer.
- **Simpler / Too simple:** one click changes the level, and teaches the tool about you.
- **Read aloud:** the page summary spoken by your browser's own voice, at no cost.

**For a whole chapter or paper**

- **Chapter guide:** the key ideas, the details that are easy to miss (definitions, conditions, numbers), and a line for every page saying *Read it*, *Skim* or *Can skip*. Plain code checks that no page was left out. Up to 150 pages in one guide.
- **Ask about this chapter:** follow-up chat that searches only that chapter and knows the guide.
- **Summarize every page:** one button makes the summary of every page in a range, in the background, with progress, stop and resume.
- **Research paper mode:** fuller page summaries with the section name, every claim and number, what results mean, and a *To question* list of weaknesses a reviewer would flag.

**Keep and find everything**

- **Notes tab:** page summaries, chats and highlights, grouped by chapter.
- **Save as .md:** all summaries of a book as one Markdown file, formulas included.
- **Highlights both ways:** highlights made in Edge or Acrobat are imported and can be removed in the app. *Download the PDF with my highlights* writes yours back for other tools.
- **Chat with the book:** hybrid search (dense + sparse embeddings, reranked) finds the right pages. Every answer shows the pages it used.

**Reading comfort**

- Light and dark theme, a dim page and a night page for the PDF, zoom (fit width, fit page, 50 to 300 percent, Ctrl + mouse wheel), a resizable panel, and a closable table of contents.
- Fonts chosen for reading: Atkinson Hyperlegible for the interface and Literata for explanations.

**Accounts and control**

- Sign in with a password, an email link or Google. Email confirmation, password reset, sign out everywhere.
- An admin page for the owner: all accounts, turn them off, delete them, make admins.
- *My skills*: every topic the tool thinks you know, with the evidence. You can change any level.
- Export all your data as JSON, or delete your account with everything in it.
- *LLM usage*: tokens and time per feature, so the cost is never a surprise.

## How it works

```mermaid
flowchart LR
    R([Reader]) -->|PDF, clicks, questions| W[React app<br/>react-pdf + KaTeX]
    W <-->|/api| B[FastAPI backend]
    B --> P[(Postgres<br/>pages, summaries,<br/>chats, highlights)]
    B --> Q[(Qdrant<br/>hybrid search index)]
    B --> F[(Book files<br/>local folder or S3)]
    B --> E[BGE-M3 + reranker<br/>embeddings, local]
    B -->|reader's own connection| C{Claude}
    C --> K[Anthropic API key]
    C --> CC[Claude Code<br/>owner only]
```

1. **Add a PDF.** The backend reads the text of every page with PyMuPDF, takes in highlights saved by other tools, and builds a search index: BGE-M3 dense and sparse vectors in Qdrant, with a chunk never crossing a page.
2. **Open a page.** Nothing is sent to Claude until you press *Explain now* (or turn on *Auto read*). The page text, and a picture of it when it has a figure, go to Claude with a fixed output shape. The result is saved, so the same page never costs twice.
3. **Ask a question.** Search finds the best parts of the book. Your saved summaries, highlights and earlier chats for those pages are added by page number, with no second search. Claude answers and names the pages it used.
4. **Learn about the reader.** A small model tags the skills a page needs. Clicks like *Simpler* and the *Check myself* answers become evidence. Plain rules, not the LLM, decide when a level changes, and the tool always asks before making explanations harder.

Every prompt lives in one file, [`backend/llm.py`](backend/llm.py). See [Change how it explains](#change-how-it-explains).

## Quick start

**You need:** Windows, macOS or Linux · [Docker Desktop](https://www.docker.com/products/docker-desktop/) · Python 3.12+ with [uv](https://docs.astral.sh/uv/) · Node.js 20+ · an [Anthropic API key](https://console.anthropic.com/settings/keys) *or* [Claude Code](https://code.claude.com/docs/en/authentication) signed in.

### 1. Get the code and install once

```powershell
git clone https://github.com/17YuvrajSehgal/AgenticBookReader.git
cd AgenticBookReader

uv venv .venv
# NVIDIA GPU (recommended for search). For CPU only, use https://download.pytorch.org/whl/cpu instead.
uv pip install --python .venv\Scripts\python.exe torch --index-url https://download.pytorch.org/whl/cu128
uv pip install --python .venv\Scripts\python.exe -r backend\requirements.txt

cd frontend; npm install; cd ..
```

On macOS or Linux, use `.venv/bin/python` instead of `.venv\Scripts\python.exe`.

### 2. Start it

**Windows: double-click `start.bat`.** It starts Docker Desktop if needed, the databases, the backend and the frontend
(each in its own window, skipped if already running), waits until everything answers, and opens the app.

**Or start the parts yourself**, in three terminals:

```powershell
docker compose up -d --wait                          # Postgres on 127.0.0.1:5433, Qdrant on 6333

cd backend
$env:OWNER_EMAIL = "you@example.com"                 # you become the owner of this copy
..\.venv\Scripts\python.exe -m uvicorn app:app --host 127.0.0.1 --port 8000

cd frontend
npm run dev                                          # open http://127.0.0.1:5173
```

### 3. Sign in and connect Claude

1. Open **http://127.0.0.1:5173** and create an account with the email you set as `OWNER_EMAIL`.
2. With no mail server set up, the confirmation link is **printed in the backend window**. Open it in the same browser.
3. Go to **Settings → Claude** and add your Anthropic API key, or use Claude Code on this computer (owner only).
4. Go back to **My books** and add a PDF.

> [!TIP]
> The first book downloads the two search models (about 4.5 GB). Reading and page summaries work right away; chat waits until the search index is ready.

## Connect Claude

Each reader connects Claude in **Settings**. The app never sends one reader's work through another reader's account.

| Way to connect | Who can use it | Billed to | How |
|---|---|---|---|
| **Anthropic API key** | every reader | the key's owner | Paste a key from [console.anthropic.com](https://console.anthropic.com/settings/keys). It is checked, stored encrypted with `APP_SECRET`, and never shown again. |
| **Claude Code on this computer** | the owner only | the owner's Claude plan | Run `claude auth login` in a terminal on the machine that runs the backend. The app only reads the sign-in status, never the login itself. |

> [!IMPORTANT]
> Anthropic does not allow an app to offer Claude.ai login to its users, or to route requests through other people's Pro, Max or Ultra plans ([Claude Code legal and compliance](https://code.claude.com/docs/en/legal-and-compliance)). That is why Claude Code is for the owner of a copy only. Anyone who wants to use their own subscription runs their own copy of this app.

The app uses **Sonnet** for explanations and answers and **Haiku** for small jobs (tagging skills, *Define*). Both can be changed with `LLM_MODEL` and `LLM_SMALL_MODEL`.

## Run on a server

One Docker image holds the backend and the built frontend, so a single address serves everything. It runs on any
Docker host: a cloud VM, Fly.io, Render, Railway. It does **not** run on Vercel or GitHub Pages, because the backend
is a long-running process with background jobs and about 4.5 GB of search models.

```bash
cp .env.example .env     # fill in APP_URL, OWNER_EMAIL, APP_SECRET, POSTGRES_PASSWORD, DOMAIN and SMTP_*
docker compose --profile app --profile https up -d --build
docker compose logs -f app
```

- **HTTPS:** the `https` profile runs Caddy, which gets a free certificate for `DOMAIN`. Point the domain's DNS at the server first. Without a domain, leave that profile out and use your host's HTTPS.
- **Safety:** Postgres, Qdrant and the app listen only on `127.0.0.1`. Only Caddy is open to the internet.
- **Size:** the image is about 3 GB and runs search on the CPU. Indexing a book takes minutes instead of seconds. Plan for at least 4 GB of RAM.
- **Claude Code inside the container** (owner only): build with `--build-arg CLAUDE_CODE=1`, then run `docker compose exec app claude auth login`. *(Not tested yet.)*

## Settings

Every setting is an environment variable. On a server they go in `.env` (see [.env.example](.env.example)). On
your own computer they can go in `local.env`, which `start.bat` reads and git ignores.

<details>
<summary><strong>All settings</strong></summary>

| Setting | What it does | Default |
|---|---|---|
| `APP_URL` | The address readers open. Links in emails and Google sign-in come back here. | `http://127.0.0.1:5173` |
| `OWNER_EMAIL` | The owner of this copy: admin page, and the only one who may use Claude Code. | the first account |
| `APP_SECRET` | Encrypts readers' API keys. Made for you in `data/secret.key` if not set. | made once |
| `ALLOW_REGISTRATION` | `0` closes sign-up to new people. | `1` |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD`, `MAIL_FROM` | Sends confirmation, sign-in and reset emails. Without it, links are printed in the backend log. | not set |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | *Continue with Google*. Redirect URI: `<APP_URL>/api/auth/google/callback`. | not set |
| `LLM_MODEL`, `LLM_SMALL_MODEL` | Models for explanations and for small jobs. | `sonnet`, `haiku` |
| `LLM_EFFORT` | How much the model thinks, API only. | `low` |
| `PREMAKE_PAGES` | With *Auto read*, page summaries made ahead of you. `0` saves usage. | `2` |
| `DATABASE_URL`, `QDRANT_URL`, `DATA_DIR` | Where Postgres, the search index and the book files are. | local Docker and `data/` |
| `S3_BUCKET`, `S3_ENDPOINT_URL` | Keep book files in S3 or an S3-compatible store. | not set |
| `POSTGRES_PASSWORD`, `DOMAIN`, `APP_PORT` | Docker on a server: database password, domain for HTTPS, where the app listens. | see `.env.example` |
| `INSECURE_DEV_LOGIN` | `1` lets an email alone sign in, with no check. Only for testing on `127.0.0.1`. | off |

</details>

## Change how it explains

All prompts are in [`backend/llm.py`](backend/llm.py), built in layers:

| To change | Edit |
|---|---|
| The teaching voice everywhere (why first, then intuition, example, formal version) | `TEACHING_STYLE` |
| What may be used as a source | `SOURCE_RULES` |
| How simple it gets for a beginner, learning or comfortable reader | `LEVEL_RULES` |
| Page summaries (books / research papers) | `PAGE_SYSTEM` / `PAPER_PAGE_SYSTEM`, plus `SUMMARY_RULES` for both |
| Chapter guides | `GUIDE_SYSTEM` |
| Chat answers, selected text, Check myself | `ANSWER_SYSTEM`, `SELECT_TASKS`, `CHECK_SYSTEM` |

Each prompt has an output shape just above it (for example, `PageCard` allows at most 5 bullets). Keep the two in
line, restart the backend, then press **Regenerate** on the pages or guides you want made again.

## What is in this repository

| Part | What it does | Start here |
|---|---|---|
| **Backend** | FastAPI app: books, page summaries, guides, chat, highlights, whole-PDF runs | [`backend/app.py`](backend/app.py) |
| **Accounts** | Sign-up, sign-in, sessions, admin page, Claude connections | [`backend/accounts.py`](backend/accounts.py) |
| **LLM layer** | Every prompt and the only code that calls Claude | [`backend/llm.py`](backend/llm.py) |
| **Search** | Chunking, BGE-M3 embeddings, Qdrant hybrid search, reranking | [`backend/search.py`](backend/search.py) |
| **PDF handling** | Page text, figures, table of contents, chapters, highlights in and out | [`backend/parsing.py`](backend/parsing.py) |
| **Reader profile** | The plain rules that change a reader's level | [`backend/reader_profile.py`](backend/reader_profile.py) |
| **Database** | All tables; runs on every start | [`backend/schema.sql`](backend/schema.sql) |
| **Frontend** | The whole app in one React file and one stylesheet | [`frontend/src/App.jsx`](frontend/src/App.jsx) |
| **Deploy** | Image, databases, HTTPS, settings | [`Dockerfile`](Dockerfile), [`docker-compose.yml`](docker-compose.yml), [`.env.example`](.env.example) |
| **Design** | The product design this was built from | [`reading-companion-design.md`](reading-companion-design.md) |

## Checks

```powershell
cd backend
..\.venv\Scripts\python.exe parsing.py                      # chapter cutting, highlight round trip
..\.venv\Scripts\python.exe search.py                       # chunking, no models needed
..\.venv\Scripts\python.exe reader_profile.py               # the rules that change a reader's level
..\.venv\Scripts\python.exe llm.py                          # one real LLM call
..\.venv\Scripts\python.exe eval_retrieval.py make --book 5 # write 50 test questions (LLM, once)
..\.venv\Scripts\python.exe eval_retrieval.py run --book 5  # Recall@5 and MRR for the 4 search modes
```

Retrieval results are saved in [`eval/`](eval).

## Troubleshooting

<details>
<summary><strong>"Check your email", but no email came</strong></summary>

No mail server is set up (`SMTP_HOST`), so the link is printed in the **backend window**. Copy it into the same browser. To send real emails, set the `SMTP_*` settings. Gmail with an [app password](https://myaccount.google.com/apppasswords) works for a small group.
</details>

<details>
<summary><strong>"Connect Claude first"</strong></summary>

Add your Anthropic API key in **Settings → Claude**. Claude Code is only offered to the owner (`OWNER_EMAIL`).
</details>

<details>
<summary><strong>Chat says search is still being prepared</strong></summary>

The search index is built once per book. On a GPU that takes seconds to a minute. On a CPU, several minutes. The first book also downloads the search models (about 4.5 GB).
</details>

<details>
<summary><strong>A page shows "No text found"</strong></summary>

The page has no text layer (a scanned page or a picture). If it has an image, the page summary still works from the picture. Search and chat cannot find words on such pages. OCR is not built in yet.
</details>

<details>
<summary><strong>The backend stops with "pool initialization incomplete"</strong></summary>

The databases are not running. Start Docker Desktop, then `docker compose up -d --wait` (or double-click `start.bat`).
</details>

<details>
<summary><strong>A long chapter guide fails with an API key</strong></summary>

With an API key, one answer is capped at 16,000 tokens, and guides longer than about 40 pages can need more. Choose a shorter part in the Chapter tab, or use Claude Code. Raising the cap is planned.
</details>

## Privacy

Everything stays in your own copy: the book files, the text of every page, summaries, chats, highlights and your
skills. Only the text (and, for pages with figures, a picture) of what you ask about is sent to Claude, through
your own connection. Passwords are stored as scrypt hashes, sessions and email links only as SHA-256 hashes, and
API keys encrypted. *Export my data* and *Delete my account* are in Settings.

## Known limits

- Text comes from the PDF's text layer. Scanned books work for page summaries only; OCR is not built in.
- Chapter guides read the text, not the figures. Pages with a figure are marked, and the page summary covers the picture.
- Only highlights are imported from other tools; underlines, drawings and sticky notes are shown but cannot be removed.
- The app keeps its own copy of each PDF. Changes never touch the file on your computer; use the download link to take your highlights along.

## License

Released under the [MIT License](LICENSE). You may use, change and share it, also commercially, as long as the
copyright notice stays with the code.

The books and papers you read stay under their own copyright. The app only keeps a copy for you, in your own
instance.
