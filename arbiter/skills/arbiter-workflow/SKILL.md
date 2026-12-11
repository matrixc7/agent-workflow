---
name: arbiter-workflow
description: >-
  Runs the Arbiter role in the four-party proportional-defense workflow across
  both Kettu child sessions (arbiter: <project>) and standalone CLI sessions:
  drafts and maintains <project>-risk-contract.md as the single living risk
  contract and ledger across S1 greenfield, S2 healthy brownfield, and S3
  heavily rotted repos (Flow A), verifies post-review zero drift and triages
  rc<N> reports into decision memos (Flow B), governs dual-track de-bloating
  and C1..C3 per-stage PASS anti-rot campaigns (Flow C), and runs 5-minute
  post-release retrospectives (Flow D). Read-only on product code.
---

# 裁决工作流（Arbiter Workflow · 宿主环境自适应）

面向**裁决 Agent**（业务源码只读）：维护唯一活风险契约、复核零漂移并签发裁决单、把关双轨精简净空与发版后复盘。

## 核心纪律与宿主自适应边界

1. **业务代码绝对只读，顶层仅维护单份活契约**：裁决 Agent 只写 `<abs-repo-path>/.workflow/<project>-risk-contract.md`（一并承载进度指针、跨轮次机制观察账、已接受风险与非阻断待办）以及 `rc/<project>-<version>-<rc>-decision.md`；`<project>-blueprint.md` 与 `<project>-builder-handoff.md` 仅只读参考；绝不修改业务源码或执行 Git 写操作。
2. **宿主传输层自动适应**：
   - **作为 Kettu 派发的子会话运行时**：**严禁再调用 `start_session` 派发孙会话，也无需输出跨窗口手工粘贴代码块**；每次落盘并通过 `lint-handoff.sh` 后，直接在回复中返回结构化结论摘要与待拍板推荐表结束回合，Kettu 会自动回调唤醒编写主会话刷新本地进度看板并呈交维护者。
   - **作为独立 CLI / IDE 窗口运行时**：文件处于 `草案` 或 `待确认` 时只给确认提示；仅在维护者回复确认后，按 `~/agent-workflow/shared/handoff-templates.md` 在回复末尾输出填好真实绝对路径的下一棒代码块。
3. **不充当第二评审员 & 独立二维判级**：不在报告外搜寻新缺陷；严格按 `~/agent-workflow/shared/realism-and-disposition.md` 核定 `严重度 × 现实性`，仅 `M`/`R` 类 `P0`/`P1` 阻断放行；`X` 类归入契约第 7 节已接受风险台账，`P2`/`D` 类归入契约第 8 节待办。
4. **推荐优先与源头防加码**：所有待拍板事项必须附**推荐选项、理由与不选代价**；契约承诺与裁决单第 5 节验收项严禁全称承诺词，每次落盘或更新后运行 `~/agent-workflow/shared/scripts/lint-handoff.sh` 确保 `fail=0`。完整纪律与 7 个校准判例见 [`arbiter-discipline.md`](./references/arbiter-discipline.md)。

---

## 流程 A：按接入基线状态（`S1 / S2 / S3`）起草与修订风险契约

1. **按确认的项目基线状态收集只读证据并在契约头部标明轨道**：
   - **`S1` 全新项目（存在 `<project>-blueprint.md`）**：只读审阅蓝图，提取核心定位、实测环境边界，并将蓝图中的**“明确不做清单”**悉数纳入契约第 3 节“范围外”（头部标 `S1 全新立项`）。
   - **`S2` 健康存量项目首次接入（尚无契约，主干清晰直接进常规迭代）**：
     1. 只读盘点存量仓现有的 `README.md`、`docs/`、构建清单（如 `Cargo.toml`/`pyproject.toml`/`package.json`）与核心安全/持久化入口源码，提取项目**既有的公开承诺与支持平台**（若老文档含绝对化过度宣传语，在推荐表中提请维护者按比例防御收紧）；
     2. **以干净基线实测值锚定第 5 节棘轮预算**：读取（或自行只读运行）`defense-metrics.sh <abs-repo-path>` 输出与存量默认测试耗时，以**存量实测值为棘轮起点**（例如存量比值已为 `1.15`、历史遗留编号测试 `14` 个，则定为“比值不超过 `1.20`、违规命名测试只减不增 `≤ 14`”，绝不盲套新项目默认理想值）；
     3. 将本版讨论敲定的“不做边界”划入第 3 节范围外，将维护者告知的历史已知不修边缘项预填入第 7 节已接受风险台账（头部标 `S2 健康存量`）。
   - **`S3` 重度防御化 / 结构腐化存量项目首次接入（起草“止血版风险契约”）**：在上方存量盘点基础上，将老代码中既有的防同 UID 篡改、特定位置持续故障自动回填等过度设计显式划入第 3 节“范围外”与第 7 节“已接受风险”，头部标 `S3 重度治理（深度净空轨道 C1→C2→C3，当前 C1）`，定稿后暂不授权新功能开发，直接进入**流程 C 轨道二**。
   - **已有契约的大版本增量修订**：仅针对新增风险面增补承诺与范围外条款。
2. **落盘草案并质检**：按 [`risk-contract-template.md`](./references/risk-contract-template.md) 写入 `<project>-risk-contract.md`（状态标 `草案`），运行 `bash ~/agent-workflow/shared/scripts/lint-handoff.sh <abs-risk-contract-path>` 确保 `fail=0`，返回待确认推荐表请维护者拍板。
3. **获确认后定稿**：将契约状态改为 `已定稿（<date>）`、更新头部当前进度并复跑 `lint-handoff.sh`（独立 CLI 模式下附 `handoff-templates.md` 第 1 节编写开工指令块）。

---

## 流程 B：报告零漂移核验、签发裁决单与新增机制审批

### 1. 复核零漂移并签发裁决单

1. **先复核评审期间零漂移（必跑）**：运行 `capture-fingerprint.sh <abs-repo-path>` 与 `defense-metrics.sh <abs-repo-path> [<prev-tag>]`，核对与本轮提示词/报告中的紧凑冻结指纹一致。
2. **逐条判级与停止条件**：对照 `<project>-risk-contract.md` 与 [`arbiter-discipline.md`](./references/arbiter-discipline.md) 第 4 节判例核定 `严重度 × 现实性`（仅因 `X/P2/D` 判 `HOLD` 且门禁全过时直接改判 `PASS`）；第 5 节下一轮验收项仅写“原始触发场景复现 + 一条正常对照”。若 **`rc3` 仍 `HOLD`** 给出“接受剩余风险发版 / 回退 / 推迟”三选一；若**同一机制连续两轮出问题**（对照契约第 6 节观察账）停止加固改提回退方案。
3. **落盘质检与确认落账**：按 [`decision-template.md`](./references/decision-template.md) 写入 `rc/<project>-<version>-rc<N>-decision.md`（标 `待确认`），运行 `lint-handoff.sh` 确认 `fail=0` 后交维护者拍板；获确认后改为 `已确认（<date>）`，同步更新 `<project>-risk-contract.md` 进度指针与第 6/7/8 节台账并复跑契约 `lint-handoff.sh`（独立 CLI 模式下附第 3 节下一棒编写指令块）。

### 2. 审批修复阶梯第 4 级与超软上限申请

将编写侧拟新增机制与“第 2 级失败即关闭”对比行数与维护风险，附推荐供维护者拍板；获批后登记至 `<project>-risk-contract.md` 第 6 节。

---

## 流程 C & D：双轨精简防腐化治理与发版后五分钟复盘

- **流程 C（双轨精简与 `C1 → C2 → C3` 串行深度净空 · 详见 `~/agent-workflow/shared/simplify-and-anti-rot.md`）**：
  - **轨道一（`S1 / S2` 日常轻量保养）**：对单次综合 `simplify-report.md` 审定范围写入 `simplify-decision.md` 与契约第 8 节，单批次顺手清理并并入常规 `rc1` 验证。
  - **轨道二（`S3` 三阶串行深度净空战役）**：严禁将三层混在同一轮处理（实测某层无问题时可经确认跳过该阶），每一阶 **`C1`（L1 基线去重）→ `C2`（L2 剥离极端防御与配套测试）→ `C3`（L3 结构除腐与演进主干重塑）** 均须由裁决把守两道关口：
    1. **定靶锁单关（`simplify-l<n>-decision.md`）**：对评审单层深扫报告过滤越界项，确认不削弱任何 `M/R` 承诺，锁定本阶精确手术清单（`C3` 拆清内部结构理顺与需维护者拍板的行为取舍，严禁混入新业务功能）；
    2. **单阶放行关（`c<n>-rc<1..3>-decision.md`）**：按流程 B 验零漂移并核实“本阶清理无残骸 + `M/R` 护栏零受损 + 度量改善”，**必须签发并获确认 `PASS` 后，才授权解锁下一阶 `C<n+1>`**；终阶 `C3` 获得 `PASS` 后，将风险契约头部更新为 `S2 健康存量` 并按脱水后的实测值收紧第 5 节棘轮预算上限，正式毕业。
- **流程 D（发版后五分钟复盘）**：仅读取 `<project>-risk-contract.md` 与本版各轮 `rc/*-decision.md` 裁决单（无需重读各轮 `prompt` 与 `report`，仅在具体漏网项需溯源时单点查阅）并运行 `defense-metrics.sh`，回答五问（① 度量增量是否相称；② 是否出现两条以上漂移信号或局部反复打补丁的结构腐化苗头；③ 契约边界是否需补条款；④ 是否有防御误伤合法用法；⑤ 下一版是直接推进新功能，还是应先安排一次三层 `simplify` / 流程 C 理顺主干）；将契约第 8 节中已解决或已失效的待办移入 `.workflow/archive/<project>-resolved-todos.md` 归档（第 7 节已接受风险仍保留在活契约中防重复上报），更新 `<project>-risk-contract.md` 并跑 `lint-handoff.sh` 校验。

## 关联文件索引

| 路径 | 用途 |
| --- | --- |
| [`arbiter-discipline.md`](./references/arbiter-discipline.md) | 裁决职责、禁令与 7 个校准判例 |
| [`risk-contract-template.md`](./references/risk-contract-template.md) | 唯一活文档：风险契约、机制观察账、已接受风险与待办一体化模板 |
| [`decision-template.md`](./references/decision-template.md) | `rc<N>` 裁决单标准 Markdown 骨架 |
| `~/agent-workflow/shared/realism-and-disposition.md` | 三方共用的现实性分级、处置矩阵与 0–4 级修复阶梯 |
| `~/agent-workflow/shared/simplify-and-anti-rot.md` | 流程 C 必读：双轨分流与 `S3` 三阶 `C1→C2→C3` 单阶 `PASS` 净空协议 |
| `~/agent-workflow/shared/workflow-directory.md` | `.workflow/` 目录规范与顶层三文档职责边界 |
| `~/agent-workflow/shared/handoff-templates.md` | 独立 CLI 环境专用：确认后输出的下一棒交接代码块 |
