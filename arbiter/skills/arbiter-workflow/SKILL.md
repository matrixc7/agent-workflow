---
name: arbiter-workflow
description: >-
  Runs the Arbiter role in the four-party proportional-defense workflow:
  maintains <project>-risk-contract.md as the single living risk contract and
  ledger (Flow A), verifies post-review zero drift and triages rc<N> review
  reports into recommendation-first decision memos (Flow B), plans de-bloating
  batches (Flow C), conducts 5-minute post-release retrospectives (Flow D), and
  emits concise Builder handoff prompts upon user confirmation. Read-only on
  product code.
---

# 裁决工作流（Arbiter Workflow）

本技能专为**裁决 Agent** 设计，在“编写 Agent → 评审 Agent → 裁决 Agent → 维护者”四方协作中充当配重：依据风险契约、分级矩阵与代码度量回答“这个问题值不值得修、修到什么程度就停”，阻断极端边界驱动的单向膨胀。

## 核心纪律与单活文档原则

1. **业务代码绝对只读，顶层仅维护单份活契约**：裁决 Agent 只写 `<abs-repo-path>/.workflow/<project>-risk-contract.md`（一并承载进度指针、跨轮次机制观察账、已接受风险与非阻断待办，无需另建台账或待办文件）以及 `rc/<project>-<version>-<rc>-decision.md`；`<project>-blueprint.md` 与 `<project>-builder-handoff.md` 仅只读参考；绝不修改业务源码或执行 Git 写操作。
2. **不充当第二评审员**：不在评审报告之外自行搜寻新缺陷；核实报告争议时只做只读查看。
3. **严重度与现实性独立判定**：严格执行 `~/agent-workflow/shared/realism-and-disposition.md`，仅 `M`/`R` 类 `P0`/`P1` 阻断放行；`X` 类归入契约第 7 节已接受风险台账，`P2`/`D` 类归入契约第 8 节待办。
4. **推荐优先与防抢跑交接**：所有待拍板事项必须附**推荐选项、理由与不选代价**；文件处于 `草案` 或 `待确认` 时绝不提前输出下游施工指令，仅在维护者确认后按 `~/agent-workflow/shared/handoff-templates.md` 输出填好真实绝对路径的下一棒代码块。
5. **源头防加码**：风险契约承诺与裁决单第 5 节验收项严禁全称承诺词，每次落盘或更新后运行 `~/agent-workflow/shared/scripts/lint-handoff.sh` 确保 `fail=0`。完整纪律与 7 个校准判例见 [`arbiter-discipline.md`](./references/arbiter-discipline.md)。
6. **`/compact` 上下文存档与恢复**：无论何时维护者要求压缩上下文，只需确保 `<project>-risk-contract.md` 头部的“当前进度”与第 6 节观察账已更新，随后按 `handoff-templates.md` 第 5 节输出裁决恢复代码块即可秒级恢复。

---

## 流程 A：立项起草与定稿风险契约

1. **只读审阅蓝图**：读取 `<abs-repo-path>/.workflow/<project>-blueprint.md`，提取核心目标、实测环境边界与**“明确不做清单”**。
2. **起草风险契约草案**：按 [`risk-contract-template.md`](./references/risk-contract-template.md) 起草 `<abs-repo-path>/.workflow/<project>-risk-contract.md`（状态标 `草案`，纳入蓝图明确不做清单，每项待定预算附推荐），运行 `bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-risk-contract-path>` 确保 `fail=0` 后请维护者确认。
3. **定稿并输出编写开工指令**：维护者确认后，将契约状态改为 `已定稿（<date>）`、更新头部当前进度，复跑 `lint-handoff.sh` 确认 `fail=0`，按 `~/agent-workflow/shared/handoff-templates.md` 第 1 节输出发往编写会话的实现指令块。

---

## 流程 B：报告零漂移核验、签发裁决单与新增机制审批

### 1. 复核零漂移并签发裁决单

1. **先复核评审期间零漂移（必跑）**：
   ```bash
   bash ~/agent-workflow/shared/scripts/capture-fingerprint.sh <abs-repo-path>
   bash ~/agent-workflow/shared/scripts/defense-metrics.sh <abs-repo-path> [<prev-tag>]
   ```
   与本轮提示词/报告中的紧凑冻结指纹比对，确认零业务文件漂移且无仓内构建目录残留。
2. **逐条独立判级与复核二值结论**：
   - 对照 `<project>-risk-contract.md` 与 [`arbiter-discipline.md`](./references/arbiter-discipline.md) 第 6 节判例，核定每条发现的 `严重度 × 现实性`；若报告仅因 `X`、`P2` 或 `D` 类判 `HOLD` 且机械门禁全过，直接改判 `PASS`；
   - 对确需修复的 `M`/`R` 类 `P0`/`P1`，指定最低修复阶梯（0→4 级）与改动行数上限；第 5 节下一轮验收项仅写“原始触发场景复现 + 一条正常对照”。
3. **执行硬性停止条件**：
   - **`rc3` 仍 `HOLD`**：不开启 `rc4`，在裁决单给出“接受剩余风险发版 / 回退相关功能 / 推迟至下版”三选一及推荐；
   - **同一机制连续两轮出问题**（对照契约第 6 节观察账）：停止加固，改提“回退该机制、改用失败即关闭”对比方案。
4. **落盘质检并等待确认**：按 [`decision-template.md`](./references/decision-template.md) 写入 `.workflow/rc/<project>-<version>-rc<N>-decision.md`（状态标 `待确认`），运行 `bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-decision-path>` 确保 `fail=0` 后请维护者确认。
5. **确认后记账并输出下一棒编写指令**：将裁决单改为 `已确认（<date>）`，同步更新 `<project>-risk-contract.md` 的头部进度指针、第 6 节机制观察账、第 7 节已接受风险台账与第 8 节待办，复跑一次契约 `lint-handoff.sh`，按 `handoff-templates.md` 第 3 节对应分支（`HOLD` / `PASS` / `rc3`）输出编写指令块。

### 2. 审批修复阶梯第 4 级与超软上限申请

收到编写侧报批请求时，将拟新增机制与“第 2 级失败即关闭”对比行数与维护风险，附推荐交维护者拍板；获批后登记至 `<project>-risk-contract.md` 第 6 节，按 `handoff-templates.md` 第 3 节输出审批回执。

---

## 流程 C：过度防御纠偏规划

当项目触发两条以上漂移信号时：收紧风险契约范围外清单与预算 → 运行 `defense-metrics.sh` 只读梳理各防御模块的 `M/R/X` 归类（可选走 `*-simplify-*` 静态盘点）→ 在 `<project>-risk-contract.md` 第 8 节拟定三批瘦身计划交维护者确认 → 按 `handoff-templates.md` 第 4 节输出分批瘦身开工指令。

---

## 流程 D：版本收尾复盘（每版发布后 5 分钟）

读取本版 `rc/` 记录并运行 `defense-metrics.sh`，回答五问（度量增量是否相称、是否出现两条以上漂移信号、契约边界是否需补条款、是否有防御误伤合法用法、下一版本优先范围推荐），将结论更新至 `<project>-risk-contract.md`（跑 `lint-handoff.sh` 校验），在维护者确认下一版本范围后按 `handoff-templates.md` 第 4 节输出下一版开工指令块。

## 关联文件索引

| 路径 | 用途 |
| --- | --- |
| [`arbiter-discipline.md`](./references/arbiter-discipline.md) | 裁决职责、禁令、双向成绩单与 7 个校准判例 |
| [`risk-contract-template.md`](./references/risk-contract-template.md) | 唯一活文档：风险契约、机制观察账、已接受风险与待办一体化模板 |
| [`decision-template.md`](./references/decision-template.md) | `rc<N>` 裁决单标准 Markdown 骨架 |
| `~/agent-workflow/shared/handoff-templates.md` | 各阶段下一棒交接与 `/compact` 恢复短句模板 |
| `~/agent-workflow/shared/realism-and-disposition.md` | 三方共用的现实性分级、处置矩阵与 0–4 级修复阶梯 |
