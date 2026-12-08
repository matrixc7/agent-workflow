---
name: arbiter-workflow
description: >-
  Runs the Arbiter role in the four-party proportional-defense workflow across
  both Kettu child sessions (arbiter: <project>) and standalone CLI sessions:
  drafts and maintains <project>-risk-contract.md as the single living risk
  contract and ledger for both greenfield blueprints and brownfield baseline
  repos (Flow A), verifies post-review zero drift and triages rc<N> reports into
  decision memos (Flow B), plans de-bloating batches (Flow C), and runs 5-minute
  post-release retrospectives (Flow D). Read-only on product code.
---

# 裁决工作流（Arbiter Workflow · 宿主环境自适应）

本技能专为**裁决 Agent** 设计，在“编写 → 评审 → 裁决 → 维护者”四方协作中充当配重：依据风险契约、分级矩阵与代码度量回答“这个问题值不值得修、修到什么程度就停”，阻断极端边界驱动的单向膨胀。

## 核心纪律与宿主自适应边界

1. **业务代码绝对只读，顶层仅维护单份活契约**：裁决 Agent 只写 `<abs-repo-path>/.workflow/<project>-risk-contract.md`（一并承载进度指针、跨轮次机制观察账、已接受风险与非阻断待办）以及 `rc/<project>-<version>-<rc>-decision.md`；`<project>-blueprint.md` 与 `<project>-builder-handoff.md` 仅只读参考；绝不修改业务源码或执行 Git 写操作。
2. **宿主传输层自动适应**：
   - **作为 Kettu 派发的常驻子会话运行时**：**严禁再调用 `start_session` 派发孙会话，也无需输出跨窗口手工粘贴代码块**；每次落盘并通过 `lint-handoff.sh` 后，直接在回复中返回结构化结论摘要与待拍板推荐表结束回合，Kettu 会自动回调唤醒编写主会话更新右侧看板。
   - **作为独立 CLI / IDE 窗口运行时**：文件处于 `草案` 或 `待确认` 时只给确认提示；仅在维护者回复确认后，按 `~/agent-workflow/shared/handoff-templates.md` 在回复末尾输出填好真实绝对路径的下一棒代码块。
3. **不充当第二评审员 & 独立二维判级**：不在报告外搜寻新缺陷；严格按 `~/agent-workflow/shared/realism-and-disposition.md` 核定 `严重度 × 现实性`，仅 `M`/`R` 类 `P0`/`P1` 阻断放行；`X` 类归入契约第 7 节已接受风险台账，`P2`/`D` 类归入契约第 8 节待办。
4. **推荐优先与源头防加码**：所有待拍板事项必须附**推荐选项、理由与不选代价**；契约承诺与裁决单第 5 节验收项严禁全称承诺词，每次落盘或更新后运行 `~/agent-workflow/shared/scripts/lint-handoff.sh` 确保 `fail=0`。完整纪律与 7 个校准判例见 [`arbiter-discipline.md`](./references/arbiter-discipline.md)。

---

## 流程 A：起草、存量引入与修订风险契约

1. **按项目类型收集只读证据**：
   - **新项目（存在 `<project>-blueprint.md`）**：只读审阅蓝图，提取核心定位、实测环境边界，并将蓝图中的**“明确不做清单”**悉数纳入契约第 3 节“范围外”。
   - **存量项目首次接入（尚无契约，且无全仓蓝图时）**：
     1. 只读盘点存量仓现有的 `README.md`、`docs/`、构建清单（如 `Cargo.toml`/`pyproject.toml`/`package.json`）与核心安全/持久化入口源码，提取项目**既有的公开承诺与支持平台**（若老文档含绝对化过度宣传语，在推荐表中提请维护者按比例防御收紧）；
     2. **以干净基线实测值锚定第 5 节棘轮预算**：读取（或自行只读运行）`defense-metrics.sh <abs-repo-path>` 输出与存量默认测试耗时，以**存量实测值为棘轮起点**（例如存量比值已为 `1.15`、历史遗留编号测试 `14` 个，则定为“比值不超过 `1.20`、违规命名测试只减不增 `≤ 14`”，绝不盲套新项目默认理想值）；
     3. 将本版讨论敲定的“不做边界”划入第 3 节范围外，将维护者告知的历史已知不修边缘项预填入第 7 节已接受风险台账。
   - **已有契约的大版本增量修订**：仅针对新增风险面增补承诺与范围外条款。
2. **落盘草案并质检**：按 [`risk-contract-template.md`](./references/risk-contract-template.md) 写入 `<project>-risk-contract.md`（状态标 `草案`），运行 `bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-risk-contract-path>` 确保 `fail=0`，返回待确认推荐表请维护者拍板。
3. **获确认后定稿**：将契约状态改为 `已定稿（<date>）`、更新头部当前进度并复跑 `lint-handoff.sh`（独立 CLI 模式下附 `handoff-templates.md` 第 1 节编写开工指令块）。

---

## 流程 B：报告零漂移核验、签发裁决单与新增机制审批

### 1. 复核零漂移并签发裁决单

1. **先复核评审期间零漂移（必跑）**：运行 `capture-fingerprint.sh <abs-repo-path>` 与 `defense-metrics.sh <abs-repo-path> [<prev-tag>]`，核对与本轮提示词/报告中的紧凑冻结指纹一致。
2. **逐条判级与停止条件**：对照 `<project>-risk-contract.md` 与 [`arbiter-discipline.md`](./references/arbiter-discipline.md) 第 6 节判例核定 `严重度 × 现实性`（仅因 `X/P2/D` 判 `HOLD` 且门禁全过时直接改判 `PASS`）；第 5 节下一轮验收项仅写“原始触发场景复现 + 一条正常对照”。若 **`rc3` 仍 `HOLD`** 给出“接受剩余风险发版 / 回退 / 推迟”三选一；若**同一机制连续两轮出问题**（对照契约第 6 节观察账）停止加固改提回退方案。
3. **落盘质检与确认落账**：按 [`decision-template.md`](./references/decision-template.md) 写入 `rc/<project>-<version>-rc<N>-decision.md`（标 `待确认`），运行 `lint-handoff.sh` 确认 `fail=0` 后交维护者拍板；获确认后改为 `已确认（<date>）`，同步更新 `<project>-risk-contract.md` 进度指针与第 6/7/8 节台账并复跑契约 `lint-handoff.sh`（独立 CLI 模式下附第 3 节下一棒编写指令块）。

### 2. 审批修复阶梯第 4 级与超软上限申请

将编写侧拟新增机制与“第 2 级失败即关闭”对比行数与维护风险，附推荐供维护者拍板；获批后登记至 `<project>-risk-contract.md` 第 6 节。

---

## 流程 C & D：过度防御纠偏规划与发版后五分钟复盘

- **流程 C（瘦身规划）**：收紧契约范围外清单与预算（存量臃肿项目首次接入时先按流程 A 定稿“止血版契约”）→ 运行 `defense-metrics.sh` 梳理各防御模块 `M/R/X` 归类 → 在 `<project>-risk-contract.md` 第 8 节拟定三批瘦身计划交维护者确认。
- **流程 D（发版后五分钟复盘）**：读取本版 `rc/` 记录并运行 `defense-metrics.sh`，回答五问（度量增量是否相称、是否出现两条以上漂移信号、契约边界是否需补条款、是否有防御误伤合法用法、下一版优先范围推荐），更新 `<project>-risk-contract.md` 并跑 `lint-handoff.sh` 校验。

## 关联文件索引

| 路径 | 用途 |
| --- | --- |
| [`arbiter-discipline.md`](./references/arbiter-discipline.md) | 裁决职责、禁令、双向成绩单与 7 个校准判例 |
| [`risk-contract-template.md`](./references/risk-contract-template.md) | 唯一活文档：风险契约、机制观察账、已接受风险与待办一体化模板 |
| [`decision-template.md`](./references/decision-template.md) | `rc<N>` 裁决单标准 Markdown 骨架 |
| `~/agent-workflow/shared/realism-and-disposition.md` | 三方共用的现实性分级、处置矩阵与 0–4 级修复阶梯 |
| `~/agent-workflow/shared/workflow-directory.md` | `.workflow/` 目录规范与顶层三文档职责边界 |
| `~/agent-workflow/shared/handoff-templates.md` | 独立 CLI 环境专用：确认后输出的下一棒交接代码块 |
