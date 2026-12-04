# project-handover

A Claude Code skill for **packaging a project for migration to a new machine** — before a
computer reset, device change, or long-term archive.

It produces a self-contained handover folder with:

- a full git repository copy (working tree + `.git`, all branches and tags);
- a single-file `git bundle` archival copy;
- evidence, logs, reports, release packages, and deployment copies;
- seven handover documents (orientation, status, restore, manifest, history, AI rules,
  handover record);
- SHA256 checksums and a file list;
- a **verification record** proving that a clone of the bundle rebuilds/tests.

The point is not "copy the folder". The point is a package that a different machine and a
different human or AI can use without asking "what is missing?".

## Install

Copy this folder into your Claude Code skills directory:

```powershell
# user-level (all projects)
Copy-Item -Recurse -Force . "$HOME\.claude\skills\project-handover"

# or project-level
Copy-Item -Recurse -Force . ".claude\skills\project-handover"
```

Restart Claude Code or start a new session so the skill is discovered.

## Use

Ask naturally, for example:

- "这个电脑要初始化了，把项目迁移交接一下。"
- "Package this project for a new machine."
- "Make a handover folder I can read directly after the reset."

The skill walks through preflight, package build, documentation, verification, and
publishing. It creates a folder like:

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
├── artifacts/
├── claude-memory/
├── claude-history/
└── related-work/
```

## Helpers

Optional Windows PowerShell helpers:

```powershell
# Build the mechanical part: repo copy + bundle + artifacts + manifests
.\scripts\New-HandoverPackage.ps1 `
  -ProjectPath D:\work\myapp `
  -OutputRoot "D:\all task" `
  -ArtifactPaths D:\work\myapp\logs, D:\work\myapp\release

# Verify: fsck, bundle verify, checksums, clone, optional build
.\scripts\Verify-HandoverPackage.ps1 `
  -PackagePath "D:\all task\myapp-handover-2026-12-04" `
  -BuildCommand powershell `
  -BuildArgs '-NoProfile','-ExecutionPolicy','Bypass','-File','build.ps1','-Test','-RunTest'
```

The helpers are convenience only; `SKILL.md` contains the full manual workflow.

## Structure

```
.
├── SKILL.md
├── README.md
├── references/
│   ├── checklist.md
│   ├── doc-templates.md
│   ├── platform-notes.md
│   └── case-study-mo-trainer.md
└── scripts/
    ├── New-HandoverPackage.ps1
    └── Verify-HandoverPackage.ps1
```

## Status

Technical scaffold only. The full open-source documentation (license, contribution guide,
repository description, release notes) is intentionally deferred until after the target
machine is initialized.
