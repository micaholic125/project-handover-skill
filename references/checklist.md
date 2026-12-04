# Handover Checklist

Use this as the execution checklist. Tick each item; do not skip verification.

---

## 0. Before starting

- [ ] Confirm the project path and the destination root (absolute paths).
- [ ] Confirm the project name used in folder/file names.
- [ ] Ask: **is the destination on the machine that will be wiped?**
      If yes, say plainly: *this folder is not a backup until it is copied off the machine.*
- [ ] Confirm whether the package may include memory/history (local-only) and whether a
      related project should be preserved separately.
- [ ] Confirm whether the user wants a public GitHub repo. **Do not create or push one
      without explicit permission.**

---

## 1. Preflight — git

- [ ] `git status --short` is empty. If not: commit or stash with the user's consent.
- [ ] Record `HEAD` (`git log -1 --format='%h %ci %s'`).
- [ ] List local branches (`git branch -vv`).
- [ ] List tags (`git tag`).
- [ ] List remotes (`git remote -v`).
- [ ] List stashes (`git stash list`).
- [ ] List worktrees (`git worktree list`).
- [ ] Compare each local branch with its own remote (`git ls-remote --heads origin`).
      Do **not** use `origin/main` as "the remote".
- [ ] Check for unpushed commits per branch. Report facts, not a single global number.
- [ ] Check worktree branches for uncommitted changes before removing worktree metadata.

## 2. Preflight — non-git assets

- [ ] `git status --ignored --short` reviewed.
- [ ] `du -sh` reviewed for large directories.
- [ ] Identified:
  - [ ] calibration/config/results that cannot be regenerated;
  - [ ] evidence/logs/reports;
  - [ ] release packages/installers/manuals;
  - [ ] deployment directories outside the repo;
  - [ ] related projects outside the repo.
- [ ] Decided include/exclude for each, and documented the reason.
- [ ] Checked for generated caches that should be excluded (`node_modules`, `__pycache__`,
      `dist`, `build`, `.pytest_cache`, `target`, `obj`, `bin`).

## 3. Preflight — privacy and size

- [ ] Searched for secrets:

  ```bash
  rg -n --hidden \
    -e 'password' -e 'passwd' -e 'secret' -e 'token' \
    -e 'api[_-]?key' -e 'BEGIN .*PRIVATE KEY' \
    -e 'gho_' -e 'github_pat_' -e 'AKIA[0-9A-Z]{16}' \
    -e 'C:\\Users\\' -e '/home/' .
  ```

  (Adjust patterns; avoid printing full secret values into logs.)
- [ ] Confirmed `.env`, credentials, private keys, and personal config are excluded.
- [ ] Confirmed memory/history/logs/evidence are marked local-only.
- [ ] Listed large files and documented whether they are included or a prerequisite.
- [ ] If a secret is found: stop, tell the user, do not copy it into the package or push.

## 4. Build the package

- [ ] Created `<output-root>/<project>-handover-YYYY-MM-DD/`.
- [ ] Created `repo/`, `artifacts/`, and optional `claude-memory/`, `claude-history/`,
      `related-work/`.
- [ ] Staged repo copy with `git checkout-index -a`.
- [ ] Copied `.git` including all refs.
- [ ] Removed `.git/worktrees` (after checking worktrees were clean).
- [ ] Verified staged `git status` is clean.
- [ ] Verified staged `HEAD` and `HEAD^{tree}` match the source.
- [ ] Created `git bundle --all`.
- [ ] `git bundle verify` passes.
- [ ] Recorded the final ref count from `git bundle list-heads`.
- [ ] Copied artifacts with timestamps preserved.
- [ ] Kept user settings separate from repo defaults; documented which restores what.
- [ ] Copied memory/history only if requested; marked local-only.
- [ ] Copied related work separately and labeled it as not part of this project.
- [ ] Did not move or delete any original file.

## 5. Write the docs

- [ ] `00-START-HERE` — orientation, read order, one required action, quick facts.
- [ ] `01-STATUS-AND-NEXT` — done/not done, versions, branches, baseline, next steps.
- [ ] `02-RESTORE-AND-VERIFY` — prerequisites, restore, build/test, expected output,
      troubleshooting.
- [ ] `03-MANIFEST-AND-CHECKSUMS` — inventory, authority, exclusions, checksum usage.
- [ ] `04-HISTORY-AND-DECISIONS` — timeline, decisions and reasons, pitfalls, pointers.
- [ ] `05-AGENT-RULES` — user preferences, hard constraints, git/privacy/admin rules.
- [ ] `06-HANDOVER-RECORD` — what was done, exact results, what was not done, discrepancies.
- [ ] `repo/说明-仓库副本与bundle.md` — repo copy vs bundle, restore commands, remote reset.
- [ ] Every claim marked **verified**, **not verified**, or **assumption**.
- [ ] Exact numbers included (pass/fail counts, refs, files, sizes).
- [ ] Jargon explained on first use.

## 6. Verify

- [ ] `git bundle verify` passes.
- [ ] Bundle cloned to a **clean temp directory**.
- [ ] Clone `git status` is clean.
- [ ] Clone `HEAD` is the expected commit.
- [ ] Project build/test command run **inside the clone**.
- [ ] Build/test output captured into `artifacts/verification/`.
- [ ] Clone does not depend on the original project path.
- [ ] `git fsck --full` on the repo copy exits 0.
- [ ] Dangling objects explained (normal, not corruption).
- [ ] `sha256sum -c checksums.sha256.txt` passes.
- [ ] Source and staged `HEAD^{tree}` match.
- [ ] Temp clone cleaned up.
- [ ] Results recorded in `06`.

## 7. Commit and publish

- [ ] Handover log written/appended; local commit made.
- [ ] No source changes unless the user asked for them.
- [ ] `git push` only with explicit permission.
- [ ] If creating a public repo: explicit permission received.
- [ ] Before push: `git status --short`, `git ls-files`, secret scan.
- [ ] Confirmed no memory/history/logs/evidence/user settings are tracked.
- [ ] `gh repo create --public --source . --remote origin --push` (only if authorized).
- [ ] Verified `gh repo view --json url,visibility,defaultBranchRef`.
- [ ] No full open-source process unless asked (license/README extras can wait).

## 8. Final report

- [ ] Conclusion first: done / not done / blocked.
- [ ] Exact path to the handover folder.
- [ ] One required action: copy the whole folder off the machine.
- [ ] What was verified, with numbers.
- [ ] What was not verified.
- [ ] What was not done (no source changes, no push, no game-directory changes).
- [ ] Any discrepancies or decisions the user should know about.

---

## Quick privacy scan for a public repo

```bash
# tracked files only
git ls-files -z | xargs -0 rg -n \
  -e 'password' -e 'secret' -e 'token' -e 'api[_-]?key' \
  -e 'BEGIN .*PRIVATE KEY' -e 'C:\\Users\\' -e '/home/' || true
```

If the scan finds a real secret: **do not push**. Remove it from the index and history
only with the user's explicit approval; rotating the secret is usually required.
