---
name: project-handover
description: Package a project for migration to a new machine before a computer reset or device change (项目迁移交接 / 电脑重置前打包带走). Use when the user asks to hand over, migrate, transfer, archive, or back up a project, or wants a self-contained handover folder with git history, evidence, restore steps, checksums, and verification.
metadata:
  version: "1.0.0"
---

# Project Handover

Build a **self-contained handover package** that a different machine — and a different
human or AI — can use without asking "what is missing?".

The package is not "a copy of the folder". It is a verified, documented, privacy-checked
snapshot of the project: source, history, evidence, restore steps, and a record of what was
and was not verified.

## Outcomes

A folder, conventionally:

```
<output-root>/<project>-handover-YYYY-MM-DD/
├── 00-START-HERE-先读我.md
├── 01-项目现状与下一步.md
├── 02-恢复与验证步骤.md
├── 03-文件清单与校验.md
├── 04-历史与关键决策摘要.md
├── 05-给接手的AI-工作守则.md
├── 06-本次交接记录-YYYY-MM-DD.md
├── checksums.sha256.txt
├── file-list.txt
├── repo/
│   ├── <project>/                         # full working tree + .git
│   ├── <project>-all-refs-YYYY-MM-DD.bundle
│   └── 说明-仓库副本与bundle.md
├── artifacts/
│   ├── 证据与日志/                         # evidence, logs, reports
│   ├── 交付物/                             # release packages, manuals
│   ├── 配置与校准/                         # config/calibration data
│   ├── 部署副本/                           # deployed copy, if any
│   └── verification/                      # build/test/verification logs
├── claude-memory/                         # optional, local-only
├── claude-history/                        # optional, local-only
└── related-work/                          # optional, clearly labeled
```

Adapt names and language to the project and the user. The numbered docs are the important
part; the folder names are a convention.

## Non-negotiables

1. **Verify, don't assume.** A package is done only after a clone of its bundle has been
   rebuilt/tested in a clean temporary directory.
2. **Preserve history.** No `git gc --prune=now`, no history rewrite, no force push.
3. **Never publish private data.** Memory, session transcripts, logs, evidence, `.env`,
   credentials, private keys, personal paths, and user settings stay out of public repos.
4. **Do not push without explicit permission.** Local commits are normal. `git push` and
   creating a repository require the user's explicit instruction for that action.
5. **Report honestly.** Separate "verified" from "not verified"; record what was not done.
6. **Do not move the originals.** Copy; leave the source project usable.

## Phase 0 — Preflight

### 0.1 Locate the project and destination

Confirm:

- absolute path of the project;
- absolute path of the destination root (create the handover folder inside it);
- project name used for folder/file names;
- whether the destination is on the same machine that will be wiped.

> **Critical:** if the destination is on the same machine that will be reset, tell the user
> in plain words that the folder is not a backup until it is copied to another device.

### 0.2 Git health

```bash
PROJECT="/absolute/path/to/project"

git -C "$PROJECT" status --short
git -C "$PROJECT" log -1 --format='%h %ci %s'
git -C "$PROJECT" branch -a
git -C "$PROJECT" tag
git -C "$PROJECT" remote -v
git -C "$PROJECT" stash list
git -C "$PROJECT" worktree list
```

Rules:

- **Working tree must be clean.** If dirty, commit or stash with the user's consent.
  Do not silently package uncommitted work; it will not be in the bundle and may be lost.
- **Compare each local branch with its own remote counterpart.** Do not use `origin/main`
  as "the remote" — this produces false "N commits ahead" reports on feature branches.
- **Worktree branches are often placeholders** pointing at the same commit as `main`.
  Count final refs after cleanup; do not assume the branch list you saw is what the package
  will contain.

### 0.3 Find non-git assets

```bash
git -C "$PROJECT" status --ignored --short
du -sh "$PROJECT"/*
```

Look for:

- calibration/config/results that cannot be regenerated;
- evidence, logs, exported reports;
- release packages, installers, manuals, screenshots;
- deployment directories outside the repo;
- related projects in sibling folders.

### 0.4 Privacy and size

- Search for secrets: `.env`, `credentials`, `token`, `password`, private keys,
  personal paths, email addresses.
- If the environment provides a secret scanner, use it; otherwise use `rg` with a
  pattern list (see `references/checklist.md`).
- List large files. Decide: include (needed evidence) or document as a prerequisite
  (game binaries, SDKs, model weights).
- Never put `claude-history`, `claude-memory`, logs, or evidence in a public repo.

### 0.5 Ask only what you cannot infer

Ask the user only for genuinely ambiguous decisions:

- destination root;
- include/exclude list for large or private assets;
- whether memory/history should be preserved;
- whether a related project should be preserved separately.

If the user is non-technical, make it a **multiple-choice question** with pros/cons and a
recommended option first. Do not ask open-ended technical questions.

## Phase 1 — Choose the package layout

| Component | Source | Notes |
| --- | --- | --- |
| Repo copy | `git checkout-index` + `.git` | **Primary source of truth**; directly usable |
| Bundle | `git bundle create --all` | Single-file archival copy; verified by cloning |
| Artifacts | ignored/untracked dirs | Copy originals; do not move |
| Memory | AI memory dir | Optional; local-only |
| History | session transcript | Optional; local-only; never public |
| Related work | sibling project | Preserve separately; label it as not part of this project |

Use **both** the repo copy and the bundle:

- the repo copy is convenient and preserves branch names;
- the bundle survives a lost or corrupted `.git`.

## Phase 2 — Build the package

### 2.1 Create directories

```bash
DATE="$(date +%Y-%m-%d)"
OUT="/absolute/output-root/${PROJECT_NAME}-handover-${DATE}"
mkdir -p "$OUT"/{repo,artifacts,claude-memory,claude-history,related-work}
```

### 2.2 Staged repo copy (tracked files + full `.git`)

```bash
mkdir -p "$OUT/repo/$PROJECT_NAME"
git -C "$PROJECT" checkout-index -a --prefix="$OUT/repo/$PROJECT_NAME/"
cp -a "$PROJECT/.git" "$OUT/repo/$PROJECT_NAME/.git"
rm -rf "$OUT/repo/$PROJECT_NAME/.git/worktrees"

git -C "$OUT/repo/$PROJECT_NAME" status --short
git -C "$OUT/repo/$PROJECT_NAME" log --oneline -3
git -C "$OUT/repo/$PROJECT_NAME" branch
git -C "$OUT/repo/$PROJECT_NAME" tag
```

Why:

- `checkout-index` writes **tracked files only**; ignored/untracked assets go to `artifacts`.
- Removing `.git/worktrees` prevents dangling worktree metadata from the old machine.
  Check first that every worktree has no uncommitted changes.
- Verify the staged `HEAD^{tree}` equals the source `HEAD^{tree}`.

On Windows, prefer paths with forward slashes for Git arguments. Test paths containing
spaces.

### 2.3 Bundle

```bash
git -C "$PROJECT" bundle create "$OUT/repo/$PROJECT_NAME-all-refs-$DATE.bundle" --all
git -C "$PROJECT" bundle verify "$OUT/repo/$PROJECT_NAME-all-refs-$DATE.bundle"
git bundle list-heads "$OUT/repo/$PROJECT_NAME-all-refs-$DATE.bundle" | wc -l
```

Record the final ref count. `--all` includes heads, tags, remote-tracking refs, `HEAD`, and
any worktree refs that still exist. Do not quote a count from an earlier run.

### 2.4 Copy artifacts

```bash
# examples; adapt to the project
cp -a "$PROJECT/dist/config/." "$OUT/artifacts/config/"
cp -a "$PROJECT/logs/." "$OUT/artifacts/logs/"
cp -a "$PROJECT/release/." "$OUT/artifacts/release/"
```

- Preserve timestamps (`cp -a` / `robocopy`).
- Keep **user settings** separate from **repo defaults**. If two `config.json` files differ,
  copy both and explain which one restores the user's actual environment.
- Copy deployment folders as-is; do not modify the game/target directory.

### 2.5 Optional memory and history

```bash
cp -a "<claude-memory-dir>/." "$OUT/claude-memory/"
cp -a "<session-transcript>.jsonl" "$OUT/claude-history/"
```

Mark these **local-only** in the docs. Do not put them in a public repo.

### 2.6 Manifests

```bash
cd "$OUT"
find . -type f \
  ! -path './repo/*/.git/*' \
  ! -name 'checksums.sha256.txt' \
  ! -name 'file-list.txt' \
  -print0 | sort -z | xargs -0 sha256sum > checksums.sha256.txt

find . -type f \
  ! -path './repo/*/.git/*' \
  ! -name 'file-list.txt' \
  ! -name 'checksums.sha256.txt' \
  -printf '%10s\t%p\n' | sort -k2 > file-list.txt
```

- **Exclude `.git` internals from checksums.** `git status` can rewrite `.git/index`,
  causing false failures. Use `git fsck` for repository integrity.
- Exclude the manifest files themselves.
- On Windows, use the provided `scripts/New-HandoverPackage.ps1` or `Get-FileHash`.

## Phase 3 — Write the handover docs

Use `references/doc-templates.md` for skeletons. Each doc has one job:

| File | Job |
| --- | --- |
| `00-START-HERE...` | Orientation: what this is, read order, one required action, quick facts |
| `01-...现状与下一步` | What is done, what is not, versions, branches, baseline, next steps |
| `02-...恢复与验证` | Prerequisites, restore from repo copy or bundle, build/test, expected output, troubleshooting |
| `03-...清单与校验` | Inventory, authority order, exclusions, checksum usage |
| `04-...历史与决策` | Condensed timeline, key decisions and reasons, pitfalls, pointers |
| `05-...工作守则` | User preferences, hard constraints, git/privacy/admin rules, memory usage |
| `06-...交接记录` | What was done this session, exact verification results, what was not done, discrepancies |
| `repo/说明...` | Repo copy vs bundle, restore commands, remote reset |

Rules for the docs:

- Lead with the conclusion and the exact path.
- Mark each claim: **verified**, **not verified**, or **assumption**.
- Include exact numbers (pass/fail counts, ref counts, file counts, sizes).
- Explain jargon the first time; the user may be non-technical.
- Do not rewrite old logs. Add a correction note instead.

## Phase 4 — Verify (required)

1. **Bundle integrity**

   ```bash
   git bundle verify "$BUNDLE"
   ```

2. **Clone the bundle into a clean temp directory**

   ```bash
   TMP="$(mktemp -d)"
   git clone -b "$BRANCH" "$BUNDLE" "$TMP/repo"
   git -C "$TMP/repo" status --short
   git -C "$TMP/repo" log --oneline -3
   ```

3. **Run the project's build and test inside the clone.** Capture the full output into
   `artifacts/verification/`. The clone must not depend on the original project path.

4. **Repository integrity**

   ```bash
   git -C "$OUT/repo/$PROJECT_NAME" fsck --full
   ```

   Exit code 0 is what matters. `dangling commit/tree` lines are normal leftovers from
   amended commits or removed worktrees; they are not corruption.

5. **Checksums**

   ```bash
   cd "$OUT"
   sha256sum -c checksums.sha256.txt
   ```

6. **Tree comparison**

   ```bash
   git -C "$PROJECT" rev-parse 'HEAD^{tree}'
   git -C "$OUT/repo/$PROJECT_NAME" rev-parse 'HEAD^{tree}'
   ```

7. **Clean up** the temp clone. Do not leave it in the destination.

8. **Record** the exact results in `06`.

If the clone cannot build, the package is **not done**. Fix and repeat.

## Phase 5 — Commit and publish

- Write or append the project's handover log; commit locally.
- `git push` only when the user explicitly asked for that push.
- Before any public push:

  ```bash
  git status --short
  git ls-files
  rg -n "password|token|secret|api[_-]?key|BEGIN .*PRIVATE KEY|C:\\\\Users\\\\|/home/" .
  ```

  Confirm that `claude-memory`, `claude-history`, logs, evidence, `.env`, and user
  settings are **not** tracked.

- Creating a public repo requires explicit user permission. Example:

  ```bash
  gh repo create <owner>/<repo> --public --source=. --remote=origin --push
  gh repo view <owner>/<repo> --json url,visibility,defaultBranchRef
  ```

- Do not do a full open-source process unless asked. A minimal README is enough.
  License, CONTRIBUTING, releases, and marketing copy can wait.

## Phase 6 — Report

Give the user:

1. **Conclusion first:** done / not done / blocked.
2. **Exact path** to the handover folder.
3. **One required action:** copy the whole folder to the new machine or external storage
   before the old machine is wiped.
4. **What was verified:** build/test results, bundle clone result, checksum result.
5. **What was not verified:** game/hardware-specific behavior, missing prerequisites.
6. **What was not done:** no source changes, no push, no game-directory changes, etc.

If the user is non-technical, keep the report short and put the details in `00` / `06`.

## Pitfalls

| Pitfall | Handling |
| --- | --- |
| Worktree branches disappear | They may be placeholders pointing at `main`; count final refs and explain |
| `.git` is hidden | Transfer tools may skip it; verify `git status` after copying |
| Bundle clone remote is the bundle | `git remote set-url origin <github-url>` after restore |
| `git fsck` shows dangling objects | Normal; exit code 0 is the criterion |
| `.git/index` checksum churn | Exclude `.git` from checksums; use `git fsck` |
| Windows paths with spaces | Quote; use `-LiteralPath` in PowerShell; test the script |
| UTF-8 and BOM | PowerShell 5.1 reads non-BOM as ANSI; use ASCII in scripts or UTF-8 BOM |
| UAC / admin app | Automation must use a self-exiting smoke mode; never leave an unclosable window |
| Two config files differ | Keep both; say which one restores user settings |
| Binary hashes differ | Build timestamps change exe hashes; compare source trees, not binaries |
| Local release vs remote attachment | Record both; do not assume they are identical |
| "Ahead of remote" false alarm | Compare each branch with `git ls-remote --heads origin`, not `origin/main` |
| Destination on the wiped machine | Say plainly: not a backup until copied off |
| Private data in public repo | Scan before push; memory/history/logs stay local |

## References

- `references/checklist.md` — preflight, package, verification, privacy, final checks.
- `references/doc-templates.md` — skeletons for docs 00–06 and the repo restore note.
- `references/platform-notes.md` — Windows/POSIX commands, encoding, hidden files, UAC.
- `references/case-study-mo-trainer.md` — a real handover with exact numbers and lessons.
- `scripts/New-HandoverPackage.ps1` — optional Windows helper for repo copy + bundle +
  artifacts + checksums.
- `scripts/Verify-HandoverPackage.ps1` — optional Windows helper for bundle clone,
  checksums, `git fsck`, and a user-supplied build command.
