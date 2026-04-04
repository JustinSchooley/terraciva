# Git history (reference)

This repo did not lose a long chain of commits: work landed as a **single initial commit** on `master`, then history was adjusted for GitHub’s file-size rules and aligned onto `main`.

## Timeline

| Step | What happened |
|------|----------------|
| 1 | First commit on `master` included the full TerraCiv tree and `usa_arcgis_servers.pdf` (~116 MB). |
| 2 | That commit was **amended** so the PDF was removed from Git and listed in `.gitignore` (GitHub rejects blobs over 100 MB). The tree of tracked files is otherwise the same as today. |
| 3 | `main` on GitHub had been created separately (unrelated first commit). `master` was **merged into** `main` with unrelated histories allowed, producing merge commit `794af85`. |
| 4 | Branch `master` was deleted locally and on the remote after the merge. |

## What you see in `git log`

- **`794af85`** — merge of `main` and `master`.
- **`18b7cda`** — current “initial” TerraCiv commit (PDF not in Git).
- **`983580c`** — original GitHub `main` initial commit (separate root).

## Pre-amend snapshot (local only)

The commit **before** the amend still exists in this clone as **`d2a5c27`** (same files as `18b7cda`, plus `usa_arcgis_servers.pdf`). It is not on any branch; it may be garbage-collected eventually.

- View: `git show d2a5c27 --stat`
- Local tag (if created): `git show archive/initial-commit-pre-amend`

**Do not push** that commit or a tag pointing at it to GitHub: the PDF exceeds GitHub’s limit.

## If you want granular history later

Use small commits as you change files (`git add` / `git commit` often), or keep a running changelog in version control (e.g. `CHANGELOG.md`) alongside Git.
