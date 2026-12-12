# claude-code-toolkit

### ✨ Edit once. Every Claude gets smarter.

![claude-code-toolkit: ticket workflow and measured token savings](assets/banner.svg)

**English** · [Tiếng Việt](README.vi.md)

Rules, skills and scripts that make **Claude Code** work like a careful developer: short answers, low token usage, a repeatable ticket
workflow, lint exactly like CI before pushing, never leaking secrets, testing in a real browser — installable on any machine, for any project.

> 💡 **One place for everything that works.** Your best rules, skills and scripts live in this one repo — every machine and project
> links to it, so you **edit once, commit, and every setup gets it** (`git pull` to update). Got an improvement?
> **Fork it, commit, and open a pull request** — contributions are welcome.

> The rules and skills themselves are written in Vietnamese (the author's language). Claude reads them fine and **replies in the language
> you pick at install time** — English, Vietnamese, or anything you type. MIT licensed.

### Measured, not promised

| | Result | Source |
|---|---|---|
| **rtk** output compression | **82.9%** fewer tokens — 50.3M saved over 16,113 commands | `rtk gain`, 2 months of daily work |
| **Graphify** + toolkit search rule | **18/18** correct (vs 17/18 without a graph), **−26%** tokens, **−11%** cost, 7 turns instead of 10 | 15 headless sessions on a 1.9k-file NestJS codebase |
| Graphify's stock rule (for comparison) | −50% tokens but only 15.5/18 — skims and misses details | same benchmark |
| Weekly limit | **63%** of Claude Pro after a full work week on **Opus 5.5 (medium–high effort)**, multi-repo project — [screenshot](assets/weekly-usage.png) | Claude usage panel, 1 day before reset |

Full method, per-run tables and limits: **[docs/benchmarks.md](docs/benchmarks.md)**.

**Contents:** [Platform support](#platform-support) · [Quick start](#quick-start) · [New project workspace](#set-up-a-workspace-for-a-new-project) · [Service scripts + logs](#run-services-and-keep-logs) ·
[Task workflow](#the-task-workflow) · [Cheat sheet](#cheat-sheet) · [Rules, skills, memory](#rules-skills-memory--what-goes-where) ·
[Leak protection](#leak-protection-for-contributors) · [Benchmarks](docs/benchmarks.md)

---

## Platform support

**v0.1 supports Ubuntu only** — tested on **Ubuntu 20.04 LTS, X11 session** (bash 5, jq, whiptail).

| Platform | Status |
|---|---|
| Ubuntu (X11) | ✅ supported and tested |
| Other Linux distros | ⚠️ likely works, untested — please open an issue with the output |
| Ubuntu on Wayland | ⚠️ rules, skills and most scripts work; the UI fallback (`ui.sh`, xdotool) needs X11 ("Ubuntu on Xorg" at login) |
| macOS | ⏳ planned — rules and skills already work; `safe-run.sh` (systemd) and `ui.sh` (xdotool) need macOS equivalents |
| Windows (WSL) | ⏳ planned |

`./install.sh --version` prints the installed version; the installer warns when it runs on an untested platform.

## Quick start

```bash
git clone https://github.com/longhubk/claude-code-toolkit.git
cd claude-code-toolkit
./install.sh
```

1. **Tick the components** you want: ↑↓ to move · `Space` to tick / untick · `Enter` to install.
2. **Pick the reply language:** Tiếng Việt / English / Other (type a name, e.g. `日本語`).
3. Start a new Claude Code session — done.

No dialog: `./install.sh --yes --lang en` · only some parts: `./install.sh --only rules-core,task --lang en` · preview: add `--dry-run`.

| Task | Command |
|---|---|
| Uninstall everything (restores your old files) | `./install.sh --uninstall` |
| Update | `git pull` — everything is symlinked, no reinstall needed |
| Add / remove components, change language | run `./install.sh` again |
| List components | `./install.sh --list` |

`install.sh` records everything it puts into `~/.claude` (`~/.claude/.toolkit-manifest`); uninstall removes **exactly** that.
Files replaced during install are kept in `~/.claude/.toolkit-backup/<install time>/`.

### Machine-wide components

| Id | Default | What you get |
|---|---|---|
| `rules-core` | ✅ | Concise answers · ask before writing files · communication (explain jargon, precise UI directions, do only what was asked, fix its own rules when corrected) |
| `rules-eng` | ✅ | Rules for security · tokens · code / git / CI · docs · local services · investigation; plus 4 skills: `local-stack`, `ci-lint-ship`, `hand-over-commands`, `investigate` |
| `rtk` | ✅ | [rtk](https://github.com/rtk-ai/rtk): a hook that compresses command output (60–90% fewer tokens) |
| `task` | ✅ | The `/task <KEY>` skill chain + `/bug`, `/env-check`, `/handoff` commands |
| `graphify` | ✅ | Search code through a graph (Graphify) before grepping |
| `brainstorm` | ✅ | `brainstorming` → `writing-plans` skills (adapted from [obra/superpowers](https://github.com/obra/superpowers), MIT): clarify intent one question at a time, compare 2–3 approaches, approved design doc in `docs/specs/`, then a task-by-task plan in `docs/plans/` |
| `chrome-mcp` | ⬜ | chrome-devtools MCP connected to Chrome on port 9222 |
| `prefs` | ⬜ | Personal preferences: model, effort, theme (restored on uninstall) |

---

## Set up a workspace for a new project

A **workspace** is one folder holding the toolkit, your code repos, and the project's docs, logs and run scripts:

```text
my-workspace/
├── claude-code-toolkit/      ← git clone the toolkit here (its own repo)
├── my-api/  my-web/          ← your code repos (their own repos)
├── CLAUDE.md                 ← PROJECT-ONLY rules: repo map, secret files, domain rules
├── AGENTS.md                 ← short version for other AI tools (Cursor, Codex, Copilot)
├── .claude/
│   ├── settings.json         ← safe allow / deny permissions + LOG_GREP_DIR
│   └── task-config.md        ← details for /task: base branches, CI lint command, service scripts, DB queries
├── docs/
│   ├── srs/                  ← requirement docs from the client (SRS, specs, Q&A) — read-only
│   ├── tasks/<status>/<KEY>/ ← one folder per ticket
│   ├── research/  handoffs/
├── scripts/                  ← <service>-up.sh, one file per service
├── logs/<service>/           ← service logs (last 5 files)
├── secrets/                  ← (optional) client credentials, mode 700
└── infra/compose/            ← (optional) docker compose for local DB / cache
```

**Steps:**

```bash
mkdir my-workspace && cd my-workspace
git clone https://github.com/longhubk/claude-code-toolkit.git
./claude-code-toolkit/install.sh                    # first time on this machine: install rules + skills
./claude-code-toolkit/install.sh --project .        # scaffold the workspace (checklist: base, agents, docs, scripts, logs, gitignore, secrets, infra)
git clone <your code repos>                         # clone your repos into the same folder
```

Then fill in the `…` parts of `CLAUDE.md` (repo map, secret files) and `.claude/task-config.md` (base branches, CI lint command, service scripts).
Not sure what to write? Just run `/task <KEY>` — the skill asks for exactly the missing fields and saves your answers.

- Existing files are **never overwritten**. Remove with `install.sh --uninstall --project .` — it deletes only untouched files and empty folders.
- **Don't copy the shared rules into the project's `CLAUDE.md`** — duplicates cost tokens and drift apart.

---

## Run services and keep logs

Each service gets **one script** in `scripts/`. The script calls `run-logged.sh`, which prints to the terminal and writes a log file at the same time;
Claude reads logs through `log-grep.sh` (a few summary lines instead of the whole file — saves tokens).

```text
scripts/api-up.sh ──► run-logged.sh api -- npm run start ──► logs/api/api_20261211-093000.log ──► log-grep.sh api
                       (terminal + file, keeps 5 files, redacts tokens)                         (status codes, slow requests, grouped errors, keywords)
```

**Create a script for a service:**

1. Copy the template: `cp scripts/example-up.sh scripts/api-up.sh`
2. Edit the CONFIG block:
   ```bash
   NAME=api                     # service name = log folder: logs/api/
   REPO="$WS/my-api"            # the service's repo
   PORT=3001
   CMD=(npm run start)          # how to start it
   ```
3. Run it in a **VSCode terminal**: `./scripts/api-up.sh`. It refuses to start if the port is already taken (no duplicate instances).
4. Add the service to the "Service local" table in `.claude/task-config.md` — from then on Claude starts / stops / restarts it by typing into
   that terminal (skill `local-stack`), so you don't have to.

**Logs:**

| | |
|---|---|
| Written to | `logs/<NAME>/<NAME>_<YYYYmmdd-HHMMSS>.log` |
| Kept | the 5 newest files (`--keep N` or `LOG_KEEP=N`); older ones are deleted |
| Redacted | `Bearer xxx` / `Basic xxx` → `<redacted>` before writing **and** before printing |
| Read | `~/.claude/toolkit/bin/log-grep.sh api --since 09:30 -k createOrder` |

Without a script: `~/.claude/toolkit/bin/run-logged.sh web -- npx next dev -p 3000`.

---

## The `/task` workflow

In Claude Code type **`/task PROJ-123`** (or just `123`). Claude runs the whole loop and only stops where a human is needed.

```mermaid
flowchart LR
  A["0 · Plan<br/>classify, pick steps"] --> B["1 · task-intake<br/>ticket + SRS + code"]
  B --> C["2 · task-implement<br/>branch, code, tests, CI lint"]
  C --> D{"UI change?"}
  D -- yes --> E["3 · task-ui-test<br/>real Chrome"]
  D -- API only --> F["3 · task-api-test<br/>Postman vs local API"]
  E --> G["4 · task-review<br/>/code-review + /simplify"]
  F --> G
  G --> H["5 · task-ship<br/>commit, push, PR, handoff"]
```

**Each step, and the files it writes into `docs/tasks/<status>/<KEY>/`:**

| Step | What Claude does | Files |
|---|---|---|
| 0 · Plan | Finds / creates the task folder, classifies it (UI / API / docs), picks the steps, writes the plan. **Stops once** for your OK (unless you said "just do it") | `notes.md` |
| 1 · Intake | Reads the ticket + screenshots / chat you pasted, finds the relevant parts of `docs/srs/`, works out the repo and the real base branch, reads the right code, lists questions **each with a default answer** | `notes.md` (summary, questions) |
| 2 · Code | Branches from the base, writes code + unit tests, builds, **runs the exact CI lint command on the whole repo**, compares test results with the base branch (separate worktree), records manual post-deploy steps | `manual-steps.md` |
| 3 · Test | UI: Playwright in a real Chrome window (xdotool fallback), before / after screenshots. API: adapts an existing Postman collection and runs it against the local API. Cross-checks logs + DB | `ui-test.md` + `ui-test/*.png` · `api-test.md` |
| 4 · Review | `/code-review` + `/simplify` + generic and project checklists; re-runs affected tests after fixes | `notes.md` |
| 5 · Ship | **Only when you say "commit / push / ship".** Rebases on the latest base, lints + tests again, asks before commit, asks before push, writes the PR, hands off to QA | `pr.md` · `docs/handoffs/` |

- **`notes.md` is the task's dashboard:** `📍 Where we are` + the `✅ Progress` table + `Remaining / blocked`. Running `/task <KEY>` again resumes exactly there.
- **Unanswered questions don't block coding** — Claude follows the default answer. Paste the reply (screenshot / message) and Claude records it on the right question.
- **It only stops for:** plan approval · a new question for someone · a data-writing button not in the plan · commit / push.
- **Requirement docs:** drop the client's files (SRS, specs, agreed Q&A) into `docs/srs/` without renaming. The skill searches them by ticket keywords;
  if the SRS disagrees with the ticket, it becomes a question with the exact quote.

---

## Cheat sheet

### Commands you type in Claude Code

| Type | Does |
|---|---|
| `/task PROJ-123` | Runs a whole ticket (see above). `/task 12 13` = several tickets in a row |
| `/bug <description>` | A reproducible bug report from the template, sensitive data redacted |
| `/handoff <KEY>` | Dev → QA handoff file with real test / lint results |
| `/env-check` | Checks the local stack (Node, docker, ports, each repo's branch) — never prints secrets |
| `/code-review`, `/simplify` | Review the diff / clean it up (built into Claude Code; `/task` calls them during review) |

### Skills Claude picks up on its own

| Skill | When |
|---|---|
| `task-intake` → `task-implement` → `task-ui-test` / `task-api-test` → `task-review` → `task-ship` | The `/task` steps; each can be asked for directly ("UI-test this task", "review the task code") |
| `local-stack` | Start / stop / restart services (types into the VSCode terminal), debug "it won't start" |
| `ci-lint-ship` | Before any commit / push; CI lint failed; fixing a commit in the middle of a pushed PR chain |
| `hand-over-commands` | Before giving you commands to run — it dry-runs them first |
| `investigate` | "Why does…", confusing bugs — real requests / logs / DB, no guessing |

### Scripts (`~/.claude/toolkit/bin/`)

| Script | Does | Needs |
|---|---|---|
| `run-logged.sh` | Run a service, keep the last 5 log files, redact tokens | bash |
| `log-grep.sh` | Summarise a log: status codes, slow requests, grouped errors, keywords | Python 3 |
| `safe-run.sh` | Run builds / tests in a RAM / CPU-limited cage so the machine never freezes | Linux, systemd |
| `ui-pw.mjs` | Drive a real Chrome with Playwright, pick elements by name, exit codes tell when to fall back | Node ≥ 18, `npm i -g playwright-core` |
| `ui.sh` | Fallback: click / type / screenshot by coordinates; type commands into the VSCode terminal | X11, `xdotool` |
| `postman-run.mjs` | Run a Postman collection against a **local** API (other hosts are refused) | Node |
| `graphify.sh` | Code search over an offline graph that rebuilds itself per commit | `uv tool install graphifyy` |
| `blocklist-suggest.py` | Collect people / company / unusual names in a project to add to your blocklist | Python 3 |

---

## Rules, skills, memory — what goes where

Three layers, to stay **correct** and **cheap**:

| Layer | Loaded into a session | Used for |
|---|---|---|
| **Rules** (`rules/*.md`) | In full, every session | Essentials every session needs — kept short |
| **Skills** (`skills/*/SKILL.md`) | One description line; body only when used | Detailed, situational procedures |
| Claude **memory** | One index line; body when relevant | **Temporary** facts about the machine (which DB is in use, VPN is on…) |

When you correct Claude or give a new instruction, it picks the place by asking *"will this still be true in 3 months, on another project?"*:
general practice → toolkit rule / skill · project-only practice → `CLAUDE.md` / `task-config.md` · temporary fact → memory. **Never practices in memory.**

**Rules included:** `output-style` (short answers) · `ask-before-write` · `communication` · `security` (highest priority) ·
`token-discipline` · `code-git-ci` · `docs` · `local-services` · `investigation` · `code-search` · `rtk`.

---

## Leak protection for contributors

`install.sh` turns on 3 git hooks for your toolkit clone (or run `./install.sh --dev`):

| Hook | Blocks when |
|---|---|
| `pre-commit` | an added line, a file name, or **the committer's name / email** matches a blocked word |
| `commit-msg` | the commit message matches a blocked word |
| `pre-push` | any commit in the repo matches a blocked word |

The blocklist lives **outside the repo**: `~/.claude/toolkit-blocklist.txt` (or `$TOOLKIT_BLOCKLIST`) — one case-insensitive regex per line —
because it contains the very company / client / people names you want to keep out. Hooks only catch words **on the list**; to find missing ones:

```bash
~/.claude/toolkit/bin/blocklist-suggest.py ~/my-workspace    # candidates: commit authors, email / URL domains, unusual words repeated in docs
```

The script only prints; review it and add lines yourself. This repo contains only the generic parts.

## Requirements

`jq` (required by `install.sh`), `whiptail` (the dialogs — preinstalled on Ubuntu; otherwise use `--yes` / `--only`).
Other tools are only needed for the matching component — `install.sh` lists what is missing. The UI scripts need Linux with X11.

## License

MIT — see [LICENSE](LICENSE).
