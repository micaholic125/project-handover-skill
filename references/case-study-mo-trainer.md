# Case Study: MO-Trainer, 2026-12-04

A real handover executed with this skill. Use it to calibrate scope and expectations,
not as a rigid template.

Project: MO-Trainer — an external-memory trainer for *Mental Omega 3.3.6*.
Public repo: <https://github.com/micaholic125/MO-Trainer>

---

## Situation

- The machine was about to be reset; the project had to move to a new device.
- The project had a git repo, a release package, real-machine evidence, runtime logs,
  calibration data, a deployment folder under the game directory, and AI memory.
- Some assets were deliberately ignored by git (`证据归档/`, `dist/logs/`, `dist/reports/`,
  `发布包/`, `tmp-shroud/`).
- The user was non-technical and wanted a folder that the next AI could read directly.

## Package

- Location: `D:\all task\MO-Trainer-handover-2026-12-04\`
- Size: about **90 MB**, **2,467 files** (including `.git`; 1,946 without `.git`).
- Repo copy: complete working tree + `.git`; **9 local branches**, **2 tags**, HEAD `0f4ab97`.
- Bundle: `git bundle --all`, **20 refs**, 1.5 MB, verified.
- Artifacts: evidence archive (13 MB), runtime logs (5.9 MB), reports (17 MB),
  release packages (1.2 MB), calibration config, manual sources, deployed trainer folder,
  freshly built binaries, verification outputs.
- Optional: Claude memory (7 files), session transcript snapshot, a separate
  "full map vision" research project (35 MB) preserved under `related-work/` with a
  "do not mix" label.

## Verification

1. Original repo: build + self-test → **454 pass / 0 fail / 2 warnings**.
2. Bundle cloned to a clean temp directory; rebuilt and self-tested there:
   **454 / 0 / 2**, exit code `0`.
3. `git fsck --full` → exit 0; dangling objects present, normal.
4. `sha256sum -c checksums.sha256.txt` → all OK.
5. Staged `HEAD^{tree}` equaled the source tree.

The 2 warnings were environment-only: not administrator, and the game was not running.

## Problems found during the handover

### 1. Worktree placeholder branches vanished

The repo initially listed 13 local branches, including four `worktree-agent-*` branches.
They were temporary worktree registrations, all pointing at `main`'s commit. After
`.git/worktrees` was removed, the final repo copy had **9 named branches**. No unique
commits were lost.

**Lesson:** count refs after cleanup; do not quote a branch count from before the
worktree metadata was removed. Explain the difference in the handover record.

### 2. Two `trainer.json` files differed

- Repo default: `authorNote.suppress = false`.
- Deployed copy: `authorNote.suppress = true` (the user's actual choice).

Both were kept, with a note that the deployed copy restores the user's environment.

**Lesson:** user settings and repo defaults are different artifacts. Keep both and say
which is which.

### 3. Local release package vs GitHub release attachment

- Local `MO-Trainer-v1.0.4.zip`: 200,508 bytes, 7 files, includes `COPYRIGHT.md`.
- GitHub Release asset: 197,664 bytes, 6 files, no `COPYRIGHT.md` (the user chose not to
  replace the attachment).

**Lesson:** record both; do not assume "same version" means "same files".

### 4. Rebuilt exe hash differed from the release exe

The build embeds a build timestamp. Same source, different timestamp → different SHA256.

**Lesson:** compare source trees, not binary hashes, when checking reproducibility.
Use the release binary for delivery.

### 5. `CLAUDE.md` baseline was stale

The project entry doc said 453 self-test assertions; the actual count was 454.
`docs/04` already recorded 453 → 454.

**Lesson:** run the test, then correct the baseline. Do not rewrite historical logs;
add a note and update the current entry point.

### 6. `git fsck` printed dangling objects

Exit code was 0. The dangling commits/trees came from earlier amended commits and
worktree operations.

**Lesson:** document that dangling objects are normal; the exit code is the criterion.

## What made the package trustworthy

- Both the repo copy and the bundle were included.
- The bundle was **actually cloned and rebuilt**, not just verified as readable.
- Build/test output was captured into the package.
- Exact numbers were recorded in the handover record.
- The docs distinguished verified facts from unverified assumptions.
- Private material (memory, history, logs) was kept local-only and never pushed.

## Time profile

- Preflight and inventory: ~15 minutes.
- Package build and artifact copy: ~20 minutes.
- Docs: ~40 minutes.
- Verification and corrections: ~20 minutes.

For a small project, the docs dominate. That is expected: the code copy is cheap; the
context that makes it usable is the valuable part.
