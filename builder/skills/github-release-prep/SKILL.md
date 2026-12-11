---
name: github-release-prep
description: >-
  Optional Builder-side release plugin that prepares GitHub Release artifacts,
  staging scripts, and concise Chinese Release Notes in /tmp, runs pre-delivery
  privacy and workspace hygiene checks, and emits step-by-step terminal release
  commands (plus the post-release Arbiter retrospective prompt when used inside
  an agent-workflow repository). Can also be invoked standalone on any GitHub repo.
---

# GitHub Release 准备与精简 Release Notes 规范（编写侧可选插件）

本技能既可在四方工作流获得 `PASS` 放行冻结后调用，也可在未启用 `.workflow/` 的任意普通 GitHub 仓库中**独立调用**。准备版本发布或编写 GitHub Release Notes 时，严格遵循以下排版模板、交付前自检与分步交付流程。版本号 `<version>` 统一带小写 `v` 前缀（如 `v0.1.0`、`v1.2.0`）。

## 1. 精简版 Release Notes 固定排版规则

1. **统一标题格式与正文化繁为简**：
   - `gh release create` / `gh release edit` 的 `--title` 统一采用 `"<project> <version>"` 格式（例如 `--title "memo-vault v0.1.0"`）。
   - 不在 Release Notes 正文顶部加 `#` 一级大标题：GitHub Release 页面已自带版本标题，正文直接从 Commit 与许可证两行元信息开始。
2. **二级标题不加汉字序号与冗余括号**：
   - 去掉 `一、`、`二、` 等序号前缀。
   - 固定保留两个二级标题：`## 核心更新亮点`（首版可用 `## 核心特性概览`）与 `## 预编译包选型说明`（针对纯脚本、库或无预编译二进制的项目，第二个二级标题改为 `## 发行产物说明`；每个目标架构/平台仅提供单一完整发行包，不再按特性拆分多个变体包）。
3. **剔除四类冗余段落**：
   - 不写“快速校验与安装示例”代码块（已在仓库 `README.md` 说明）。
   - 不写“SHA-256 校验清单”表格（GitHub Release 附件区已原生显示 SHA-256 预览，且随包提供 `.sha256` 与 `SHA256SUMS.txt`）。
   - 不写冗长的“已验证支持范围与边界声明”引用块（如有本版明确接受的已知限制，简短列在亮点后或说明中即可）。
   - 不重复写“致谢”章节（已在仓库 `README.md` 包含）。
4. **语气、边界与隐私**：全文不使用中文全角感叹号（`U+FF01`），不使用无边界全称营销词，不包含任何宿主机个人路径、真实个人邮箱或真实账号 UUID。

### 标准模板示例

```markdown
- **源码基线提交（Commit）**：`<40-char-sha>`
- **开源许可证**：[`<SPDX>`](LICENSE)（简要合规说明）

---

## 核心更新亮点

1. **<更新模块一>**
   - <具体改进点说明>。
2. **<更新模块二>**
   - <具体改进点说明>。

---

## 预编译包选型说明

每个发行压缩包均已内置完整默认功能（<项目核心模块与关键特性简述>），并附带 `LICENSE`、`THIRD_PARTY_NOTICES.txt` 与 `BUILD_MANIFEST.txt`。

| 发行压缩包文件名 | 适用架构与运行环境说明 | 产物形态 |
| :--- | :--- | :--- |
| **`<project>-<version>-x86_64-unknown-linux-musl.tar.gz`** | **`x86_64`（Intel / AMD 64 位）**：兼容主流 Linux 服务器、容器、WSL2 与桌面环境 | 纯静态单文件 ELF（零外部动态库依赖） |
| **`<project>-<version>-aarch64-unknown-linux-musl.tar.gz`** | **`aarch64`（ARM64）**：适用于 ARM 服务器、开发板与容器环境 | 纯静态单文件 ELF（零外部动态库依赖） |
```

## 2. 预打包、交付前自检与分步命令输出

1. **在 `/tmp/<project>-<version>-release/` 预备物料**：
   - 按项目技术栈提前构建并校验全部发行产物（例如编译静态二进制的项目执行 `readelf` 零 `PT_INTERP`/`NEEDED` 检查与本机/跨架构隔离冒烟测试）。
   - 生成完整的第三方许可证声明（如 `THIRD_PARTY_NOTICES.txt`）、提交说明 `COMMIT_MSG.txt` 与标签说明 `TAG_MSG.txt`。
   - 编写提交后一键封包脚本 `finalize-release-assets.sh`：在维护者完成 `git commit` 后自动读取真实 `git rev-parse HEAD` 写入包内清单与精简版 `RELEASE_NOTES_<version>.md`，生成发行包、`.sha256` 与 `SHA256SUMS.txt` 并执行 `sha256sum -c` 自检。
2. **交付前只读卫生与脱敏核验（必跑）**：
   - 若本机存在 `~/agent-workflow/shared/scripts/capture-fingerprint.sh`，对其运行一次只读检查，确认工作区仅含预期的机械升版修改，且 `.workflow/` 与未跟踪的本地工作流规则副本均未出现在 `git status` 中；
   - 扫描 `/tmp/<project>-<version>-release/` 下的文案与当前 `git diff`，确认零 `U+FF01` 中文感叹号、零宿主机真实用户名路径与非占位符个人邮箱；
   - 若仓库存在 `.workflow/<project>-builder-handoff.md`，同步刷新记录待发布版本状态与 `/tmp/<project>-<version>-release/` 产物目录。
3. **输出分步终端命令并按宿主环境衔接版本复盘**：
   - **终端发布命令块（必出）**：按 `提交推送 -> 盯守远端 CI 全绿 -> 运行一键封包脚本 -> 打 Tag 并执行 gh release create --title "<project> <version>" -> 可选备份 .workflow/` 顺序提供供维护者亲自执行的终端命令块；
   - **发版后流程 D 五分钟复盘（仅当仓库启用 `.workflow/` 时）**：
     - **Kettu 环境**：待维护者告知“已完成发布”后，编写主会话按 `~/agent-workflow/shared/kettu-dispatch.md` 自动调用 Kettu `send_message` 通知本对话专属的 `arbiter: <project>` 执行流程 D 复盘，并在回调后运行 `render-board.sh` 刷新本地 `.workflow/<project>-board.html` 看板、在对话中呈现复盘结论；
     - **通用 CLI 环境**：按 `~/agent-workflow/shared/handoff-templates.md` 第 4 节紧随终端命令附上供复制给裁决会话的复盘指令块。

## 关联文件索引

| 路径 | 用途 |
| --- | --- |
| `~/agent-workflow/shared/kettu-dispatch.md` | Kettu 环境：发版后通过 `send_message` 自动触发裁决子会话流程 D 复盘 |
| `~/agent-workflow/shared/handoff-templates.md` | 通用 CLI 环境：输出发版后版本复盘交接代码块 |
| `~/agent-workflow/shared/scripts/capture-fingerprint.sh` | 交付前核验工作区仅含机械升版且 `.workflow/` 与本地规则副本已忽略 |
| `~/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md` | 下游裁决会话执行的流程 D 五分钟版本复盘 |
