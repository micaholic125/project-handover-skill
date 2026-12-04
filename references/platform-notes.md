# Platform Notes

Practical differences that break handover packages. Most real-world handovers happen on
Windows even when the project is cross-platform.

---

## 1. Windows: hidden `.git`

- `.git` has the hidden attribute. Explorer copies it when you copy the parent folder,
  but some transfer tools (chat apps, sync tools, "send folder" features) skip dotfiles.
- After copying, verify:

  ```powershell
  cd <repo>
  git status
  ```

  If it says "not a git repository", `.git` is missing. Restore from the bundle.

- Prefer `robocopy` for large folder copies:

  ```powershell
  robocopy "<source>" "<destination>" /E /COPY:DAT /DCOPY:T /R:2 /W:2
  ```

  `/E` includes empty directories; `/COPY:DAT` copies data, attributes, timestamps.
  Do **not** use `/MIR` against a destination that already has files you need.

## 2. Windows: paths with spaces and Chinese characters

- Quote every path: `"D:\all task\..."`.
- In PowerShell, prefer `-LiteralPath` for cmdlets that support it. `[` and `]` are
  wildcard characters in `-Path`.
- Git for Windows handles UTF-8 paths well. Older archivers may not.
- Avoid zipping the package by default:
  - `.git` may be skipped;
  - Chinese filenames may be encoded with the system code page and garble on another
    machine;
  - a folder copy preserves everything.
- If a zip is required, use a tool that stores UTF-8 names (7-Zip with UTF-8, `tar`/bsdtar)
  and test extraction on the target machine.

## 3. PowerShell 5.1

The in-box Windows PowerShell is 5.1. It does **not** support:

- ternary `? :`
- null-coalescing `??`
- null-conditional `?.`
- `&&` / `||` pipeline chains
- `using` statements for namespaces

Write scripts with `if/else`, explicit `$null -eq` checks, and `;` / separate lines.

### Encoding

- A `.ps1` file without a BOM is read as ANSI by PowerShell 5.1. Non-ASCII text
  (Chinese, accents) becomes mojibake and can produce bizarre parser errors.
- For scripts, prefer **ASCII-only messages**. If non-ASCII is required, save as
  **UTF-8 with BOM**.
- For data files, write UTF-8 **without BOM** when another tool (`sha256sum`, Python)
  will parse them. In PowerShell:

  ```powershell
  $utf8 = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllLines($path, $lines, $utf8)
  ```

- `Out-File -Encoding utf8` in PowerShell 5.1 writes a BOM. Use the .NET method above
  for manifests.

### Hashing

- `Get-FileHash -Algorithm SHA256 -LiteralPath <path>` works in PowerShell 4+.
- Git for Windows ships `sha256sum`; it is convenient for manifests and
  `sha256sum -c checksums.sha256.txt`.
- Keep the manifest paths relative (`./...` or `repo/...`), so it verifies after the
  folder is moved.

## 4. Windows: UAC and administrator apps

- If the app manifest says `requireAdministrator`, an automated `Start-Process` may show a
  UAC prompt and block. A script that kills the process afterward may be denied.
- Never leave an unclosable window on the user's desktop. Use the app's self-exiting
  smoke mode (`--smoke`, `--self-test`, etc.) if it has one.
- If the terminal is not elevated and the app requires elevation, keep the launching
  call alive until the user clicks "Yes". Do not kill the launcher first: the click
  would be delivered to a cancelled request.
- If the app writes config/logs next to the exe, copy the whole app folder, not just
  the exe.

## 5. Git: worktrees and refs

- `git worktree add` creates a branch in the shared `refs/heads` plus metadata under
  `.git/worktrees/<name>/`.
- Copying `.git` to a new machine and then deleting `.git/worktrees` removes the
  worktree metadata. Branches that existed only as worktree placeholders may disappear.
- **Check before cleanup:** every worktree should have a clean `git status`.
- **Count after cleanup:** `git branch`, `git tag`, and
  `git bundle list-heads <bundle> | wc -l` are the authoritative numbers.
- `git bundle create --all` includes heads, tags, remote-tracking refs, `HEAD`, and
  existing worktree refs. A bundle created before cleanup can contain more refs than the
  final repo copy.
- `git clone <bundle>` sets `origin` to the bundle file. Reset it:

  ```bash
  git remote set-url origin <real-remote-url>
  ```

- A bundle-cloned repo only creates a local branch for the checked-out branch. Other
  branch names become `origin/<name>` remote-tracking refs. Create local branches only
  if needed:

  ```bash
  git branch <name> origin/<name>
  ```

## 6. Git: checksums and integrity

- `.git/index` stores stat information and can be rewritten by `git status`. Exclude
  `.git` internals from `checksums.sha256.txt`.
- Use `git fsck --full` for repository integrity. Exit code 0 is the criterion.
- `dangling commit` / `dangling tree` lines are normal leftovers from amended commits,
  rebases, or removed worktrees. They are not corruption.
- Do not run `git gc --prune=now` to "clean" them; history is evidence.
- Do not rewrite history or force-push.

## 7. POSIX equivalents

```bash
# copy preserving metadata
cp -a source/. destination/

# hash manifest
find . -type f ! -path './repo/*/.git/*' \
  ! -name checksums.sha256.txt ! -name file-list.txt \
  -print0 | sort -z | xargs -0 sha256sum > checksums.sha256.txt

# file list
find . -type f ! -path './repo/*/.git/*' \
  ! -name file-list.txt ! -name checksums.sha256.txt \
  -printf '%10s\t%p\n' | sort -k2 > file-list.txt

# bundle
git bundle create project-all-refs-$(date +%F).bundle --all
git bundle verify project-all-refs-$(date +%F).bundle
```

## 8. Mac / Linux notes

- `.git` is not hidden by attribute, but file managers may still hide dotfiles.
- `cp -a` preserves timestamps; `rsync -a` is better for large trees:

  ```bash
  rsync -a --info=progress2 source/ destination/
  ```

- Resource forks and extended attributes are usually irrelevant for git repos, but
  `rsync -a` preserves them.

## 9. Large files and external dependencies

- Do not package game binaries, SDKs, model weights, or datasets unless the user asks.
  Document them as prerequisites with version/hash/path.
- If the project needs a specific runtime (e.g. .NET Framework 4.x, Node 20, Python 3.11),
  put the exact version in `02-恢复与验证步骤.md`.
- Record how to verify the dependency (version command, expected output).

## 10. Privacy

- Windows user paths (`C:\Users\<name>`) and POSIX home paths (`/home/<name>`) leak
  identity. Scan before publishing.
- Logs often contain absolute paths, usernames, tokens, or API responses. Keep logs
  local unless the user explicitly approves publishing a sanitized copy.
- Memory and session transcripts are the most sensitive: they may contain unrelated
  personal context. Keep them local-only.
