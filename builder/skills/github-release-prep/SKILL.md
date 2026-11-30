---
name: github-release-prep
description: >-
  Builder-side skill that prepares GitHub Release artifacts, staging scripts,
  and concise Chinese Release Notes, runs pre-delivery privacy and workspace
  hygiene checks, updates <project>-builder-handoff.md, and emits step-by-step
  terminal release commands plus the post-release Arbiter retrospective prompt.
---

# GitHub Release 准备与精简 Release Notes 规范（编写 Agent 专用）

准备版本发布或编写/修改 GitHub Release Notes 时，严格遵循以下排版模板、交付前自检与分步交付流程。

## 1. 精简版 Release Notes 固定排版规则

1. **统一标题格式与正文化繁为简**：
   - `gh release create` / `gh release edit` 的 `--title` 统一采用 `"<project> <tag>"` 格式（例如 `--title "agy-switch-cli v1.2.0"`）。
   - 不在 Release Notes 正文顶部加 `#` 一级大标题：GitHub Release 页面已自带版本标题，正文直接从 Commit 与许可证两行元信息开始。
2. **二级标题不加汉字序号与冗余括号**：
   - 去掉 `一、`、`二、` 等序号前缀。
   - 固定保留两个二级标题：`## 核心更新亮点`（首版可用 `## 核心特性概览`）与 `## 预编译包选型说明`（不带括号副标题；自统一全特性单包起，每个目标架构/C 库组合仅提供单一完整预编译包，不再拆分标准版与 `-all-features` 两个压缩包）。
3. **剔除四类冗余段落**：
   - 不写“快速校验与安装示例”代码块（已在仓库 `README.md` 说明）。
   - 不写“SHA-256 校验清单”表格（GitHub Release 附件区已原生显示 SHA-256 预览，且随包提供 `.sha256` 与 `SHA256SUMS.txt`）。
   - 不写冗长的“已验证支持范围与边界声明”引用块（如有本版明确接受的已知限制，简短列在亮点后或说明中即可）。
   - 不重复写“致谢”章节（已在仓库 `README.md` 包含）。
4. **语气、边界与隐私**：全文不使用中文全角感叹号（`U+FF01`），不使用无边界全称营销词，不包含任何宿主机个人路径、真实个人邮箱或真实账号 UUID。

### 标准模板示例

```markdown
**源码基线提交（Commit）**：`<40位完整Commit_SHA>`  
**开源许可证**：[`<SPDX>`](LICENSE)（简要合规说明）

---

## 核心更新亮点

1. **<更新模块一>**
   - <具体改进点说明>。
2. **<更新模块二>**
   - <具体改进点说明>。

---

## 预编译包选型说明

每个压缩包均已内置全量功能（核心 CLI、本地用量统计 `stats`、交互式看板 `tui` 与纯 Rust D-Bus 系统钥匙串自适应后端），并附带 `LICENSE`、`PROVENANCE.md`、`THIRD_PARTY_NOTICES.txt` 与 `BUILD_MANIFEST.txt`。

| 预编译压缩包文件名 | 适用架构与场景说明 | 链接方式 |
| :--- | :--- | :--- |
| **`<project>-<version>-x86_64-unknown-linux-musl.tar.gz`** | **`x86_64`（Intel / AMD 64 位）通用首选**：兼容所有主流 Linux 服务器、Docker 容器、WSL2 与图形桌面 | 100% 纯静态单文件 ELF（零外部 `.so` 依赖） |
| **`<project>-<version>-aarch64-unknown-linux-musl.tar.gz`** | **`aarch64`（ARM64）通用首选**：适用于 ARM 云服务器、树莓派与容器环境 | 100% 纯静态单文件 ELF（零外部 `.so` 依赖） |
```

## 2. 预打包、交付前自检与下一棒复盘指令输出

1. **在 `/tmp/<project>-<version>-release/` 预备物料**：
   - 提前编译并校验全部统一预编译二进制（每个目标架构单包内置完整默认特性，执行静态链接 `readelf` 零 `PT_INTERP`/`NEEDED` 检查与本机/QEMU 跨架构冒烟测试）。
   - 生成完整的 `THIRD_PARTY_NOTICES.txt`（如 Rust 项目通过 `cargo metadata --locked` 提取全量启用依赖）、`COMMIT_MSG.txt` 与 `TAG_MSG.txt`。
   - 编写提交后一键封包脚本 `finalize-release-assets.sh`：在用户完成 `git commit` 后自动读取真实 `git rev-parse HEAD` 写入包内 `BUILD_MANIFEST.txt` 与精简版 `RELEASE_NOTES_<version>.md`，生成 `.tar.gz`、`.sha256` 与 `SHA256SUMS.txt` 并执行 `sha256sum -c` 自检。
2. **交付前只读卫生与脱敏核验（必跑）并刷新交接台账**：
   - 运行 `bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path>`，确认工作区仅含预期的机械升版文件修改，且 `.workflow/` 与本地规则软链（`AGENTS.md` / `CLAUDE.md`）均未出现在 `git status` 中；
   - 扫描 `/tmp/<project>-<version>-release/` 下的文案与当前 `git diff`，确认零 `U+FF01` 中文感叹号、零宿主机真实用户名路径与非占位符个人邮箱；
   - 刷新 `<repo>/.workflow/<project>-builder-handoff.md` 记录待发布版本状态与产物目录。
3. **输出分步终端命令与下一棒复盘交接指令**：
   - 第一块：按 `提交推送 -> 盯守远端 CI 全绿 -> 运行一键封包脚本 -> 打 Tag 并执行 gh release create --title "<project> <tag>" -> 可选备份 .workflow/` 顺序提供供用户亲自执行的终端命令块；
   - 第二块（下一棒交接指令）：紧随其后附上发布完成后直接复制给**裁决会话**的代码块（填好真实项目名、版本号与绝对路径，零占位符）：
     ```text
     <真实项目名> <真实版本号> 已完成发布，请读取 <真实仓库绝对路径>/.workflow/<真实项目名>-arbiter-handoff.md 及本版记录并运行 defense-metrics.sh，按 arbiter-workflow 流程 D 做五分钟复盘，更新 <真实项目名>-risk-contract.md、<真实项目名>-backlog.md 与 <真实项目名>-arbiter-handoff.md，并给出下一版本推荐。
     ```
