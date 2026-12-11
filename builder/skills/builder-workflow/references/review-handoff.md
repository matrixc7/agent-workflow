# 阶段 R：冻结工作区与组装 `rc<N>` 评审交接包规程

> 本文件隶属于 `builder-workflow` 技能，仅在编写 Agent 完成实现或修复、准备将当前工作区冻结打包送交独立评审会话时读取执行。

## 核心不变量

- **风险契约先行且已定稿**：确认 `<abs-repo-path>/.workflow/<project>-risk-contract.md` 存在且头部状态为 `已定稿`（否则停止并请维护者先定稿契约）。
- **验收项不由编写方自定**：启用裁决会话时，复签提示词（`rc2` / `rc3`）的门禁档位与销账验收项一律原样照抄已确认裁决单第 5 节，不增不删；未启用裁决会话时，每项只写“原始触发场景复现 + 一条正常对照”。
- **比例原则与二值放行**：禁止枚举契约外的极端对抗矩阵；修复说明只写改了什么，禁含全称承诺词。除无放行结论的 `simplify` 外，所有候选评审统一采用 **`PASS` / `HOLD`** 二值结论（仅 `M`/`R` 类 `P0`/`P1` 与机械门禁失败可导致 `HOLD`）。
- **受审仓库只读（唯一例外是本轮报告）**：送审与评审期间严禁修改业务文件、就地构建或执行 Git 写操作（严禁打 `rc` 标签）。评审方唯一允许写入 `.workflow/rc/<project>-<version>-<rc>-report.md`（沙盒受限时改写 `/tmp/` 并回报路径）。
- **零虚构与严格脱敏**：指纹、行号、`nproc` 与 `/tmp` 容量均取自本轮真实只读命令输出；统一使用 `alice@example.com` 等标准占位符，零中文全角感叹号（`U+FF01`）。

---

## 1. 选定原型与门禁档位

1. **两主一辅评审原型**（放行骨架见同目录 [`prompt-templates.md`](./prompt-templates.md)，精简与防腐化骨架见 `~/agent-workflow/shared/simplify-and-anti-rot.md`）：

| 原型 | 适用轮次与范围 | 结论档 |
| --- | --- | --- |
| **`rc-review`** | **首轮放行评审（`rc1` 或 `S3` 单阶净空 `c<1..3>-rc1`）**：新项目/大版本填全仓契约范围内模块；增量版本绑定 `<prev-tag>`；`c<n>-rc1` 核验该阶清理无残骸且 `M/R` 护栏零受损 | `PASS` / `HOLD` |
| **`rc-signoff`** | **复签放行评审（`rc2` / `rc3` 或 `c<1..3>-rc2..3`）**：上一轮 `HOLD` 后的定点修复复签；只核验阻断项销账，未改动代码仅报 `M`/`R` 类 `P0`/`P1` | `PASS` / `HOLD` |
| **`simplify` / `simplify-l<1..3>`** | **定靶盘点**（`S1/S2` 轻量综合 `*-simplify-*` 或 `S3` 单层专扫 `*-simplify-l<1..3>-*`，不占 `rc1..rc3` 额度）：识别精简与结构防腐化靶点及 `M/R` 护栏清单；不是放行签核 | 无放行结论 |

2. **门禁档位**（具体技术栈命令从同目录 [`sandbox-and-gates.md`](./sandbox-and-gates.md) 按需选取）：
   - **轻量门禁**：格式检查、`git diff --check`、默认工具链静态 Lint 与默认快速测试套件（跳过重型测试），或针对单一窄问题裁剪的受影响模块回归。
   - **完整门禁**：多工具链/多特性矩阵、包含重型测试的全量套件、许可证审计、发布产物构建与隔离冒烟。每个版本只在预期为最终放行的那一轮跑一次（改动依赖、构建配置或 `unsafe`/FFI 时必跑）。

---

## 2. 采集紧凑冻结指纹与防御度量

1. 运行只读指纹与卫生检查脚本（若存在仓内构建目录先清理；若退出码为 `3` 按 `workflow-directory.md` 第 3 节补齐 `info/exclude`）：
   ```bash
   bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path>
   ```
2. 运行只读防御度量脚本：
   ```bash
   bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [<prev-tag>]
   ```
3. 通读真实 `git diff HEAD` 与未跟踪新文件，确保每条核验项绑定真实路径、符号与行号；存在未提交或未跟踪改动时，提示词须写明沙盒使用 `cp -a` 完整拷贝工作树（严禁 `git worktree`）。

---

## 3. 落盘提示词、机械质检并按宿主环境交付

1. 按 [`prompt-templates.md`](./prompt-templates.md) 对应原型骨架与 [`sandbox-and-gates.md`](./sandbox-and-gates.md) 匹配技术栈小节，写入 `<abs-repo-path>/.workflow/rc/<project>-<version>-<rc>-prompt.md`。
2. 运行机械防加码质检（脚本按文件名自动识别原型，退出码须为 `0`，并消除无依据 `WARN`）：
   ```bash
   bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-prompt-path>
   ```
3. 刷新 `<project>-builder-handoff.md` 记录已冻结送审状态，并按当前宿主环境执行交接（裁决确认前勿改动仓库）：
   - **Kettu 环境（存在 `kettu` MCP）**：按 `~/agent-workflow/shared/kettu-dispatch.md` 第 2.2 节以本对话已确认的评审方配置调用 `start_session` 拉起评审子会话并结束回合；回调唤醒后拷回 `/tmp/` 报告（如有）、调用 `mark_session_read`（所有子会话统一保留在左侧栏不自动归档）、转交本对话专属的 `arbiter: <project>`，待裁决回调后运行 `render-board.sh <abs-repo-path>` 刷新本地 `.workflow/<project>-board.html` 看板并在对话中呈现待拍板摘要与链接请维护者确认。
   - **通用 CLI 环境（无 `kettu` MCP）**：向维护者回复提示词链接、紧凑冻结简报，并按 `~/agent-workflow/shared/handoff-templates.md` 第 2 节输出供粘贴至**新建评审会话**的单行启动代码块。
