# Handover Doc Templates

Copy these skeletons into the package and fill the placeholders.
Keep exact numbers and honest verification labels.

Placeholders: `{{PROJECT}}`, `{{DATE}}`, `{{VERSION}}`, `{{BRANCH}}`, `{{HEAD}}`,
`{{PACKAGE_PATH}}`, `{{VERIFY_RESULT}}`, `{{NOT_VERIFIED}}`.

---

## `00-START-HERE-先读我.md`

```markdown
# 先读我 —— {{PROJECT}} 交接包

> 打包时间：{{DATE}}
> 打包原因：原电脑即将初始化 / 更换工作设备 / 长期归档。
> 交接包位置：`{{PACKAGE_PATH}}`

## 一句话说明

这是 **{{PROJECT}}** 的完整交接包。源码、全部 git 历史、证据、日志、发布物、
恢复步骤和验证记录都在这里。

- 项目源：{{REPO_URL}}
- 当前版本：{{VERSION}}
- 当前分支 / HEAD：`{{BRANCH}}` / `{{HEAD}}`
- 交接时验证：{{VERIFY_RESULT}}

## 如果你是用户（不懂代码）

你只需要做三件事：

1. **初始化之前**，把整个交接包文件夹复制到新电脑或移动硬盘。
   **不要只复制其中一部分。**
2. 安装项目运行所需的外部依赖（见 `02-恢复与验证步骤.md` 的准备清单）。
3. 让接手的 AI 先读本文件，再读 `repo/{{PROJECT}}/CLAUDE.md`（或项目的入口文档）。

## 如果你是接手的 AI

按顺序读，不要跳：

1. `repo/{{PROJECT}}/CLAUDE.md`（或项目入口文档）—— 硬性规则，优先级最高。
2. `01-项目现状与下一步.md`
3. `02-恢复与验证步骤.md`
4. `05-给接手的AI-工作守则.md`
5. `04-历史与关键决策摘要.md`（需要背景时）
6. `06-本次交接记录-{{DATE}}.md`（本次打包做了什么、验证到什么程度）

**动手之前先跑一次验证**（见 `02`）。如果数字对不上，先停下来查原因。

## 关键事实速查

| 项 | 值 |
| --- | --- |
| 项目 | {{PROJECT}} |
| 技术栈 / 运行环境 | {{STACK}} |
| 版本 | {{VERSION}} |
| 分支 / HEAD | `{{BRANCH}}` / `{{HEAD}}` |
| 远端 | {{REPO_URL}} |
| 交接时验证 | {{VERIFY_RESULT}} |
| 最近一次真机/生产验证 | {{LAST_REAL_VERIFICATION}} |

## 包里有什么

| 路径 | 内容 | 建议 |
| --- | --- | --- |
| `repo/{{PROJECT}}/` | 完整仓库副本（工作区 + `.git`） | 日常开发就用这一份 |
| `repo/....bundle` | 单文件 git 归档 | 备份 / 灾难恢复 |
| `artifacts/` | 证据、日志、报告、发布物、配置 | 查来源 / 交付 |
| `claude-memory/` | AI 长期记忆（可选） | 给接手的 AI 看 |
| `claude-history/` | 会话记录（可选） | 仅本地，不要上传 |
| `related-work/` | 独立项目（可选） | 仅保全，不要混用 |
| `checksums.sha256.txt` | 全部文件的 SHA256 | 完整性校验 |

## 什么不在包里（以及为什么）

- {{EXCLUDED_ITEM_1}} —— {{REASON}}
- {{EXCLUDED_ITEM_2}} —— {{REASON}}

## 完整性校验

```bash
sha256sum -c checksums.sha256.txt
```

仓库完整性：

```bash
cd repo/{{PROJECT}}
git fsck --full
git status
git log --oneline -3
```

## 最后一句

这个项目最怕的不是“进度慢”，而是“看起来做了、实际错了且无从查证”。
任何结论都要有验证方式；任何“开关能点但程序悄悄不做事”都是严重失败模式。
```

---

## `01-项目现状与下一步.md`

```markdown
# 项目现状与下一步（{{DATE}}）

## 一、项目是什么

{{ONE_PARAGRAPH}}

## 二、已交付的功能 / 已完成的工作

| 功能 / 工作 | 状态 | 验证方式 |
| --- | --- | --- |
| {{ITEM}} | 已完成 | {{EVIDENCE}} |

## 三、没有交付 / 已取消 / 已停止

| 项 | 状态 | 原因 |
| --- | --- | --- |
| {{ITEM}} | 未交付 / 已取消 | {{REASON}} |

## 四、版本与发布状态

| 项 | 值 |
| --- | --- |
| 当前版本 | {{VERSION}} |
| Git 标签 | {{TAGS}} |
| 远端仓库 | {{REPO_URL}} |
| 默认分支 | {{DEFAULT_BRANCH}} |
| 本地发布包 | {{LOCAL_RELEASE}} |
| 远端发布附件 | {{REMOTE_RELEASE}} |

> 如果本地包与远端附件不一致，写清差异和用户当时的选择，不要让接手人猜。

## 五、代码状态

- 分支：`{{BRANCH}}`
- 交接时 HEAD：`{{HEAD}}`
- 工作区：干净 / 不干净（注明）
- 最后一次改源码：{{LAST_SOURCE_COMMIT}}
- 最后一次改文档：{{LAST_DOC_COMMIT}}
- 是否有进行中的开发任务：{{ACTIVE_WORK}}

### Git 分支布局

{{BRANCH_LIST_AND_NOTES}}

## 六、验证基线

```
{{VERIFY_COMMAND}}
{{VERIFY_RESULT}}
```

- {{WARNING_1}}
- {{WARNING_2}}

> 对比数字前先确认环境（是否有外部服务/游戏在跑、权限是否一致）。

## 七、下一步建议

1. 先按 `02` 跑通编译/自检。
2. 再决定是否继续开发；当前没有“必须做完”的遗留任务。
3. {{NEXT_STEP}}

## 八、交接时点的“未验证/未复测”清单

- {{NOT_VERIFIED_1}}
- {{NOT_VERIFIED_2}}
```

---

## `02-恢复与验证步骤.md`

```markdown
# 恢复与验证步骤（新设备）

## 〇、准备清单

| 需要 | 说明 | 没有会怎样 |
| --- | --- | --- |
| {{DEPENDENCY}} | {{INSTALL_NOTE}} | {{FAILURE_MODE}} |

## 一、把交接包放到新电脑

1. 复制整个交接包文件夹。
2. 建议路径：`{{RECOMMENDED_PATH}}`（不强制；构建脚本应使用自身目录）。
3. 直接使用仓库副本：

```powershell
cd {{RECOMMENDED_PATH}}
git status
git log --oneline -3
git branch
git tag
```

如果 Git 报 `dubious ownership`：

```powershell
git config --global --add safe.directory "{{REPO_PATH}}"
```

### 如果仓库副本丢了，只用 bundle 恢复

```bash
git clone -b {{BRANCH}} "{{BUNDLE_PATH}}" {{PROJECT}}
cd {{PROJECT}}
git remote set-url origin {{REPO_URL}}
```

说明：bundle 克隆的 origin 是 bundle 文件；必须重设远端。

## 二、编译 / 构建

```bash
{{BUILD_COMMAND}}
```

期望输出：

```
{{EXPECTED_BUILD_OUTPUT}}
```

## 三、测试 / 自检

```bash
{{TEST_COMMAND}}
```

期望：

```
{{EXPECTED_TEST_OUTPUT}}
```

### 如果结果不对

1. 外部服务/游戏是否在跑？
2. 权限是否一致？
3. 构建时间是不是本次？
4. 有没有 FAIL 行？
5. 项数是否变少且没有环境解释？（严重，停下查）

## 四、冒烟测试 / 启动测试

```bash
{{SMOKE_COMMAND}}
```

- 期望：{{SMOKE_EXPECTED}}
- 如果程序需要管理员权限，自动化启动必须使用项目提供的自退出模式，
  避免在用户桌面留下关不掉的窗口。

## 五、真机 / 生产验证

1. {{STEP_1}}
2. {{STEP_2}}
3. **不要模拟点击生产界面**，除非用户明确要求并理解风险。

## 六、完整性校验

```bash
sha256sum -c checksums.sha256.txt
cd repo/{{PROJECT}}
git fsck --full
git status
```

期望：校验全 OK；`git fsck` 退出码 0；工作区干净。

## 七、常见故障排查

| 现象 | 可能原因 | 处理 |
| --- | --- | --- |
| {{SYMPTOM}} | {{CAUSE}} | {{FIX}} |

## 八、产物与写盘位置

| 路径 | 内容 |
| --- | --- |
| {{OUTPUT_PATH}} | {{OUTPUT_CONTENT}} |

项目规则：{{DATA_WRITE_RULES}}
```

---

## `03-文件清单与校验.md`

```markdown
# 文件清单与校验

> 交接包根目录：`{{PACKAGE_PATH}}`
> 总量：{{TOTAL_SIZE}}，{{TOTAL_FILES}} 个文件（含 `.git`；不含 `.git` 为 {{NON_GIT_FILES}} 个）。

## 一、顶层结构

| 路径 | 作用 | 权威性 |
| --- | --- | --- |
| `repo/{{PROJECT}}/` | 完整仓库副本 | 最高：源码与历史的唯一真源 |
| `repo/....bundle` | 单文件 git 归档 | 高：灾难恢复 |
| `artifacts/` | 证据、日志、发布物 | 证据/交付物 |
| `claude-memory/` | AI 记忆（可选） | 补充 |
| `claude-history/` | 会话记录（可选） | 仅参考，不要上传 |
| `related-work/` | 独立项目（可选） | 不属于本项目 |
| `checksums.sha256.txt` | SHA256 清单 | 完整性 |
| `file-list.txt` | 路径与大小清单 | 快速浏览 |

## 二、`repo/` 明细

| 路径 | 内容 | 备注 |
| --- | --- | --- |
| `{{PROJECT}}/` | {{REPO_FILE_COUNT}} 个文件；工作区 + `.git` | HEAD `{{HEAD}}`；{{BRANCH_COUNT}} 个分支；{{TAG_COUNT}} 个标签 |
| `....bundle` | {{BUNDLE_SIZE}}；{{BUNDLE_REFS}} 个引用 | `git bundle verify` 已通过 |

## 三、`artifacts/` 明细

| 子目录 | 文件数 | 大小 | 内容 |
| --- | ---: | ---: | --- |
| `{{SUBDIR}}` | {{COUNT}} | {{SIZE}} | {{CONTENT}} |

### 重要差异

- {{DIFFERENCE_1}}
- {{DIFFERENCE_2}}

## 四、刻意没有放进来的东西

| 项 | 原因 |
| --- | --- |
| {{ITEM}} | {{REASON}} |

## 五、完整性校验

`checksums.sha256.txt` 覆盖交接包内除 `.git` 内部文件、它自身与 `file-list.txt`
之外的所有文件（{{HASHED_FILES}} 个）。`.git` 的完整性用 `git fsck` 校验。

```bash
sha256sum -c checksums.sha256.txt
```

## 六、`file-list.txt` 怎么用

```powershell
Select-String -Path .\file-list.txt -Pattern "{{FILENAME}}"
```
```

---

## `04-历史与关键决策摘要.md`

```markdown
# 历史与关键决策摘要

> 这是“给接手人看的压缩版历史”，不是完整记录。
> 完整细节在 `repo/{{PROJECT}}/开发日志/` 与 `docs/04-开发执行步骤.md`。

## 一、时间线

| 日期 | 发生了什么 |
| --- | --- |
| {{DATE}} | {{EVENT}} |

## 二、关键决策与原因

### 1. {{DECISION}}

- **决定**：{{WHAT}}
- **原因**：{{WHY}}
- **代价**：{{COST}}

## 三、踩过的坑（同类错误不要再犯）

| 坑 | 教训 |
| --- | --- |
| {{PITFALL}} | {{LESSON}} |

## 四、到哪里找完整记录

| 想看什么 | 去哪里 |
| --- | --- |
| 每天做了什么 | `repo/{{PROJECT}}/开发日志/` |
| 阶段进度 | `repo/{{PROJECT}}/docs/04-...` |
| 需求/技术方案 | `repo/{{PROJECT}}/docs/01`、`02` |
| 原始证据 | `artifacts/` |

## 五、历史结论的可信度标注

- 进度表是“当时状态”的累积记录，“进行中”不一定代表现在有人在推进。
- 早期日志里的地址/结论如果后来被推翻，以较新的日志为准。
- 引用结论时区分“已验证”“仅离线验证”“推测”。
```

---

## `05-给接手的AI-工作守则.md`

```markdown
# 给接手的 AI —— 工作守则

> 这不是项目规则的替代品；真正的硬性规则在 `repo/{{PROJECT}}/CLAUDE.md`。

## 一、开工前十分钟

1. 读项目入口文档（`CLAUDE.md`）。
2. 读 `01` 与 `02`。
3. 跑一次构建 + 测试，记录结果。
4. 不要一上来读全部历史日志。

## 二、这位用户是谁

- {{USER_PROFILE}}
- 需要拍板的事做成选择题：好处 / 代价 / 推荐项排第一。
- 必须用术语时，先用生活化说法解释。
- 汇报先给结论，再给细节。
- 安全优先于顺手；任何“为便利牺牲安全性”的方案先讲代价。

## 三、技术红线

1. {{RED_LINE_1}}
2. {{RED_LINE_2}}

## 四、编译 / 运行约束

- {{CONSTRAINT_1}}
- {{CONSTRAINT_2}}

## 五、Git 规则

- 提交照常；推送只在用户明确要求时执行。
- 不要拿 `origin/main` 算“领先多少提交”。
- 不要重写历史、不要 force push。

## 六、记录与证据

- 每轮写 `开发日志/YYYY-MM-DD.md`。
- 未验证的事项不写进“今日完成”。
- 不修改历史交接文档，除非用户明确要求。
- 证据默认保存，不默认清理。

## 七、管理员权限

- 每次提权前说明：做什么、为什么必须提权、只读还是写入、事后怎么确认没改坏。

## 八、数据与隐私

- 配置/日志/报告写在项目自身目录。
- 不写注册表、不写系统盘，除非用户明确同意。
- 不把 memory/history/logs/evidence 推到公开仓库。

## 九、如何使用 `claude-memory`

- 直接读 `.md` 文件即可；关键规则以项目入口文档为准。
- 要让 Claude Code 自动加载：复制到新机器的
  `C:\Users\<user>\.claude\projects\<project-dir>\memory\`。

## 十、遇到不确定的事

- 不要猜；先看文档、源码、日志；找不到就问用户。
- 问用户时用选择题。
- 核实过的结论与推测要明确区分。
```

---

## `06-本次交接记录-{{DATE}}.md`

```markdown
# 本次交接记录 —— {{DATE}}

## 一、为什么做

{{REASON}}

## 二、交接前的状态核对

| 项 | 结果 |
| --- | --- |
| Git 工作区 | {{STATUS}} |
| 当前分支 | `{{BRANCH}}` |
| 交接前 HEAD | `{{HEAD_BEFORE}}` |
| 本地分支 | {{BRANCH_COUNT}} |
| 标签 | {{TAGS}} |
| 远端 | {{REPO_URL}} |
| 外部服务/游戏 | {{RUNNING_STATE}} |
| worktree | {{WORKTREE_STATE}} |

## 三、做了什么

### 1. 构建 + 测试复核（原仓库）

```
{{VERIFY_COMMAND}}
{{VERIFY_RESULT}}
```

### 2. 文档更正 / 必要修正

{{DOC_FIXES}}

### 3. 生成交接包

位置：`{{PACKAGE_PATH}}`
总量：{{TOTAL_SIZE}}，{{TOTAL_FILES}} 个文件。

| 子目录 | 大小 | 内容 |
| --- | --- | --- |
| `repo/` | {{SIZE}} | 完整仓库副本 + bundle |
| `artifacts/` | {{SIZE}} | 证据、日志、发布物 |
| ... | ... | ... |

### 4. 仓库副本与 bundle

- 仓库副本：{{BRANCH_COUNT}} 个分支、{{TAG_COUNT}} 个标签、HEAD `{{HEAD}}`。
- bundle：{{BUNDLE_REFS}} 个引用、完整历史、{{BUNDLE_SIZE}}。
- `git bundle verify`：**okay**。

### 5. 恢复性验证（关键）

```bash
git clone "{{BUNDLE_PATH}}" <temp>
cd <temp>
{{BUILD_COMMAND}}
{{TEST_COMMAND}}
```

结果：{{CLONE_VERIFY_RESULT}}，退出码 {{EXIT_CODE}}。
完整输出：`artifacts/verification/...`。

### 6. 复制了哪些原件

{{COPIED_ITEMS}}

### 7. 新增的交接文档

{{DOC_LIST}}

## 四、没有做什么（诚实标注）

- {{NOT_DONE_1}}
- {{NOT_DONE_2}}

## 五、交接时发现但未处理的细节

1. {{DETAIL_1}}
2. {{DETAIL_2}}

## 六、如何复核这份交接记录

```bash
sha256sum -c checksums.sha256.txt
git -C repo/{{PROJECT}} fsck --full
git -C repo/{{PROJECT}} status
git -C repo/{{PROJECT}} log --oneline -3
```

## 七、结论

{{CONCLUSION}}
```

---

## `repo/说明-仓库副本与bundle.md`

```markdown
# 仓库副本与 bundle 说明

## 一、`{{PROJECT}}/`：日常就用这一份

- 完整仓库：工作区 + `.git`，HEAD `{{HEAD}}`，`git status` 干净。
- 直接打开、编译、提交；不需要 clone。

### 复制时的注意

- `.git` 是隐藏文件夹；用资源管理器或 `robocopy` / `xcopy`，不要漏掉。
- 如果 `git status` 报 “not a git repository”，说明 `.git` 没复制过来，改用 bundle。
- 新机器报 `dubious ownership`：
  `git config --global --add safe.directory "<仓库绝对路径>"`。

### 为什么删掉了 `.git/worktrees`

旧机器的 worktree 元数据指向旧路径，复制后会变成悬空 worktree。
删除前已确认所有 worktree 没有未提交改动。worktree 占位分支通常指向 `main`，
没有独有提交；最终分支数按实际 `git branch` 为准。

## 二、`....bundle`：灾难恢复用

```bash
git clone -b {{BRANCH}} "{{BUNDLE_PATH}}" {{PROJECT}}-restored
cd {{PROJECT}}-restored
git remote set-url origin {{REPO_URL}}
```

- bundle 克隆的 origin 是 bundle 文件；必须重设远端。
- bundle 里 `origin/{{BRANCH}}` 可能停在最后一次推送的提交，
  本地分支可能多几个仅文档提交；这是正常的。

## 三、如果要推送到远端

只在用户明确要求时推送：

```bash
git push origin {{BRANCH}}
```

推送前确认没有把日志、证据、memory/history、用户设置推上去。

## 四、不要做的事

- 不要 `git gc --prune=now` 或删除 `.git` 对象来“清理体积”。
- 不要 `git push --force` 覆盖远端历史。
- 不要修改历史交接文档，除非用户明确要求。
```
