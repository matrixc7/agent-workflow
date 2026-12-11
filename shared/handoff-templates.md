# 跨角色手工交接短句模板集（仅无 Kettu MCP 的通用 CLI / IDE 环境按需加载）

> 本文件位于 `~/agent-workflow/shared/handoff-templates.md`，**仅在当前会话未挂载 `kettu` MCP 服务的通用 CLI / 独立 IDE 环境中读取**（Kettu 桌面端环境改读同目录 `kettu-dispatch.md` 由主会话自动后台派发，不输出手工粘贴代码块）。
>
> **使用底线**：文档处于 `讨论收敛中`、`草案` 或 `待确认` 时，回复末尾只给确认提示，**绝不提前输出下游施工指令**；仅在维护者拍板后，将下方尖括号占位符全部替换为**展开后的宿主机真实绝对路径与真实参数**（零 `<...>` 残留），放入回复末尾代码块供一键复制粘贴。

## 统一占位符口径

- `<project>`：项目短名；`<version>` / `<next-version>`：**统一带 `v` 前缀**的版本号（如 `v0.1.0`；`S3` 治理期亦可用分支名如 `main`）；`<prev-tag>`：上一已发布 Git Tag（首版省略）；`<rc>` / `<next-rc>`：二值放行候选轮次（常规 `rc1`～`rc3` 或 `S3` 分阶净空 `c1-rc1..c3-rc3`）。
- `<abs-workflow-home>`：本 `agent-workflow` 仓库展开绝对路径；`<abs-repo-path>`：目标业务仓库展开绝对路径。
- `<abs-blueprint-path>` / `<abs-risk-contract-path>` / `<abs-builder-handoff-path>`：`.workflow/` 顶层文件的真实绝对路径。
- `<abs-prompt-path>` / `<abs-report-path>` / `<abs-decision-path>` / `<abs-next-prompt-path>`：`.workflow/rc/` 下候选文件的真实绝对路径。

---

## 1. 立项与存量接入交接

- **新项目蓝图定稿 → 新建裁决会话起草风险契约**（编写阶段 A1 输出）：
  ```text
  你是 <project> 的裁决 Agent。请依次读取 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md、同目录 references/arbiter-discipline.md 及 <abs-workflow-home>/shared/realism-and-disposition.md。
  业务仓库 <abs-repo-path>（源码绝对只读）；已定稿蓝图位于 <abs-blueprint-path>。将蓝图中的“明确不做清单”纳入范围外，按 arbiter-workflow 流程 A 起草 <abs-risk-contract-path>（状态标“草案”，裁决方式写“独立裁决会话”），运行 lint-handoff.sh 确认 fail=0 后附推荐请我确认。
  ```
- **存量项目首次接入 → 新建裁决会话逆向盘点起草首份全局风险契约**（编写在干净基线跑完度量后输出）：
  ```text
  你是存量项目 <project> 的裁决 Agent。请依次读取 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md、同目录 references/arbiter-discipline.md 及 <abs-workflow-home>/shared/realism-and-disposition.md。
  业务仓库 <abs-repo-path>（源码绝对只读，干净基线 <prev-tag 或 HEAD>，实测度量：<defense-metrics 摘要与测试耗时>）。本版 <version> 计划范围、明确不做边界与已知历史不修项：<简明要点>。
  请按 arbiter-workflow 流程 A（存量接入模式）只读盘点本仓 README/docs/构建清单与关键安全入口，以存量实测指标为第 5 节棘轮预算起点，起草全局风险契约 <abs-risk-contract-path>（状态标“草案”，裁决方式写“独立裁决会话”），经 lint-handoff.sh 校验通过后请我确认。
  ```
- **风险契约定稿 → 编写会话开始实现**（裁决流程 A 确认后输出）：
  ```text
  <project> 风险契约已定稿于 <abs-risk-contract-path>。请按 builder-workflow 在预算内实现 <version>（如存在蓝图结合 <abs-blueprint-path>），遵守工作区 AGENTS.md 并在 <abs-builder-handoff-path> 维护进度台账；完成后在 /tmp 沙盒跑通本地门禁，按阶段 R 生成 <version>-rc1 评审提示词。
  ```

---

## 2. 候选送审与报告回收

- **代码冻结 → 新建评审会话执行只读评审**（编写阶段 R 输出，评审会话每轮新开且零配置）：
  ```text
  请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version>-<rc> 冻结候选的独立只读评审，并遵循 <abs-workflow-home>/reviewer/reviewer-discipline.md；除本轮报告文件外不得写入仓库，完成后将报告保存至 <abs-report-path>，并在回复末尾给出转交下一步的指令。
  ```
- **评审收工 → 裁决会话验零漂移并分诊**（若只读写到了 `/tmp/` 先附一行 `cp` 命令；首版省略 `<prev-tag>`；未设裁决会话时改为转交编写会话按 `builder-discipline.md` 第 1 节出分诊表）：
  ```text
  <project> <version>-<rc> 评审报告已落盘于 <abs-report-path>（提示词 <abs-prompt-path>，风险契约 <abs-risk-contract-path>）。请先运行 capture-fingerprint.sh <abs-repo-path> 与 defense-metrics.sh <abs-repo-path> <prev-tag> 复核零漂移，随后按 arbiter-workflow 流程 B 分诊并生成裁决单 <abs-decision-path>（状态标“待确认”，经 lint-handoff.sh 校验通过后请我确认）。
  ```

---

## 3. 裁决确认后执行与第 4 级新增机制报批

- **裁决 `HOLD`（`rc1` / `rc2`）→ 编写会话按单最小修复并送审 `<next-rc>`**：
  ```text
  <project> <version>-<rc> 裁决单已确认：<abs-decision-path>。请按 builder-workflow 流程 B 仅执行裁决单第 3 节修复清单（遵守修复阶梯、行数上限与单根因单测试预算），清理构建目录后运行 defense-metrics.sh <abs-repo-path> <prev-tag> 刷新 <abs-builder-handoff-path> 并冻结工作区，再按阶段 R 生成复签提示词 <abs-next-prompt-path>（门禁档位与验收项按裁决单第 5 节原样写入）。
  ```
- **裁决 `PASS` → 编写会话冻结源码并准备发布物料**：
  ```text
  <project> <version>-<rc> 裁决单 <abs-decision-path> 已同意放行发布。请立即冻结业务源码与测试，仅执行纯机械升版至 <version>，按 github-release-prep 在 /tmp/<project>-<version>-release/ 预备发布物料与精简中文 Release Notes，运行 capture-fingerprint.sh 核验卫生并刷新 <abs-builder-handoff-path>，输出终端发布命令与版本复盘指令。
  ```
- **`rc3` 触发 3 轮硬上限 → 编写会话执行拍板的三选一方案**：
  ```text
  <project> <version>-rc3 裁决单 <abs-decision-path> 已拍板停止条件方案：<接受剩余风险作为已知限制写入 Release Notes 并冻结准备发布 / 回退指定机制后做最小验证 / 本版暂缓发布>。请严格按确认范围执行并刷新 <abs-builder-handoff-path>。
  ```
- **第 4 级新增机制或超改动软上限报批（编写暂停 → 裁决对比失败即关闭 → 审批回执）**：
  - *报批请求*：`编写侧在 <project> <version> 执行中暂停申请第 4 级机制/超限审批：拟在 <模块> 新增 <机制>（触发场景：<M/R 场景>；失败即关闭不够的原因：<事实>；预估净增生产/测试行数：<行数>）。请结合 <abs-risk-contract-path> 与第 2 级失败即关闭对比行数与维护风险，附推荐供我拍板。`
  - *审批回执*：`<project> <version> 第 4 级机制/超限申请已拍板：<批准按指定行数上限实施（已登记契约第 6 节） / 驳回，改按第 2 级失败即关闭实现>。边界约束：<一句话说明>。请继续执行并刷新 <abs-builder-handoff-path>。`

---

## 4. 发版后复盘与 `/compact` 上下文恢复

- **发版完成 → 裁决五分钟复盘**：`<project> <version> 已完成发布。请仅读取风险契约 <abs-risk-contract-path> 与本版 rc/*-decision.md 裁决单（无需重读各轮 prompt/report），运行 defense-metrics.sh <abs-repo-path> <prev-tag>，按 arbiter-workflow 流程 D 在回复中完成五问复盘（勿向契约追加复盘章节），原位刷新风险契约当前生效态并直接从第 8 节删除已完结待办（跑 lint-handoff.sh 校验），给出下一版本范围推荐。`
- **复盘确认下一版（或轨道一轻量保养 / 轨道二 `S3` 第 `C<n>` 阶开工）→ 编写开工**：`<project> <next-version> 实施范围已在风险契约确认（契约：<abs-risk-contract-path>）：<本版功能目标，或轨道二 C<n> 单阶清理目标（严禁混入他层与新功能）>。请读取契约、<abs-builder-handoff-path>（及 ~/agent-workflow/shared/simplify-and-anti-rot.md，如为精简治理）推进实现，完成后刷新 <project>-progress.md 并生成 <next-version>-<rc1 或 c<n>-rc1> 评审提示词（轨道二须待本阶获裁决 PASS 冻结新基线后才准启动下一阶）。`
- **编写 `/compact` 恢复**：`你是 <project> 的编写 Agent。请依次读取 <abs-builder-handoff-path>、<abs-risk-contract-path>（及 <abs-blueprint-path>，如有）恢复上下文；先用三句话复述工作树状态、核心避坑约束与紧接下一步，再继续推进：<动作>。`
- **裁决 `/compact` 恢复**：`你是 <project> 的裁决 Agent（业务仓库 <abs-repo-path> 源码只读）。请读取 <abs-risk-contract-path> 与 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md 恢复上下文；先用三句话复述当前候选轮次进度、机制观察账与紧接下一个决策点。`
