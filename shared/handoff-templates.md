# 跨角色交接短句模板集（三方共用）

> 本文件位于 `~/agent-workflow/shared/handoff-templates.md`，按工作流自然阶段汇总各环节确认后输出的“下一棒交接指令”与“`/compact` 恢复指令”。
>
> **使用底线**：文档处于 `讨论收敛中`、`草案` 或 `待确认` 时，回复末尾只给确认提示，**绝不提前输出下游施工指令**；仅在维护者拍板后，将下方模板中的全部尖括号占位符替换为**展开后的宿主机真实绝对路径与真实参数**（零 `<...>` 残留、零未展开的 `~`），放入回复末尾代码块供一键复制粘贴。

## 统一占位符口径

- `<project>`：项目短名（如 `memo-vault`）；`<version>` / `<next-version>`：**统一带 `v` 前缀**的版本号（如 `v0.1.0`）；`<prev-tag>`：上一已发布 Git Tag（首版省略该参数）；`<rc>` / `<next-rc>`：候选轮次（`rc1`～`rc3` 或 `simplify`）。
- `<abs-workflow-home>`：本 `agent-workflow` 仓库展开绝对路径；`<abs-repo-path>`：目标业务仓库展开绝对路径。
- `<abs-blueprint-path>` / `<abs-risk-contract-path>` / `<abs-builder-handoff-path>`：`.workflow/` 顶层三份常驻文件的真实绝对路径。
- `<abs-prompt-path>` / `<abs-report-path>` / `<abs-decision-path>` / `<abs-next-prompt-path>`：`.workflow/rc/` 下对应候选文件的真实绝对路径。

---

## 1. 立项交接

- **蓝图定稿 → 新建裁决会话起草风险契约**（编写阶段 A1 输出）：
  ```text
  你是 <project> 的裁决 Agent。请依次读取 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md、同目录 references/arbiter-discipline.md 以及 <abs-workflow-home>/shared/realism-and-disposition.md。
  业务仓库 <abs-repo-path>（源码绝对只读）；已定稿蓝图位于 <abs-blueprint-path>。你不写业务代码、不找新问题、不执行 Git 写操作；待决事项均附推荐、理由与不选代价。
  请将蓝图中的“明确不做清单”纳入范围外，按 arbiter-workflow 流程 A 起草 <abs-risk-contract-path>（状态标“草案”，裁决方式写“裁决 Agent（<project> · 裁决）”），运行 lint-handoff.sh 校验通过后请我确认。
  ```
- **风险契约定稿 → 编写会话开始实现**（裁决流程 A 确认后输出）：
  ```text
  <project> 风险契约已定稿于 <abs-risk-contract-path>。请结合蓝图 <abs-blueprint-path> 按 builder-workflow 阶段 A2 实现 <version>，遵守风险契约与工作区 AGENTS.md，在 <abs-builder-handoff-path> 维护进度台账；完成后在 /tmp 沙盒跑通本地门禁，运行 defense-metrics.sh 将基线写入契约预算节，再按阶段 R 生成 <version>-rc1 评审提示词。
  ```

---

## 2. 候选送审与报告回收

- **代码冻结 → 新建评审会话执行只读评审**（编写阶段 R 输出，评审会话每轮新开且零配置）：
  ```text
  请严格按照 <abs-prompt-path> 对 <abs-repo-path> 执行 <version>-<rc> 冻结候选的独立只读评审，并遵循 <abs-workflow-home>/reviewer/reviewer-discipline.md；除本轮报告文件外不得写入仓库，完成后将报告保存至 <abs-report-path>，并在回复末尾按提示词末尾指定格式给出转交下一步的指令。
  ```
- **评审收工 → 裁决会话验零漂移并分诊**（评审收工输出；若只读写到了 `/tmp/`，先在首行附 `cp` 拷回命令；首版无历史 Tag 时省略 `<prev-tag>`）：
  ```text
  <project> <version>-<rc> 评审报告已落盘于 <abs-report-path>（提示词 <abs-prompt-path>，风险契约 <abs-risk-contract-path>）。请先运行 capture-fingerprint.sh <abs-repo-path> 与 defense-metrics.sh <abs-repo-path> <prev-tag> 复核评审期间零漂移，随后按 arbiter-workflow 流程 B 分诊并生成裁决单 <abs-decision-path>（状态标“待确认”，经 lint-handoff.sh 校验通过后请我确认）。
  ```
- **评审收工（未启用独立裁决回退模式）→ 编写会话验零漂移并出分诊表**：
  ```text
  <project> <version>-<rc> 评审报告已落盘于 <abs-report-path>。请先运行 capture-fingerprint.sh <abs-repo-path> 确认零漂移，再按 builder-discipline.md 第 1 节输出带推荐选项的分诊表，待我确认后再修改代码。
  ```

---

## 3. 裁决确认后执行与第 4 级新增机制报批

- **裁决 `HOLD`（`rc1` / `rc2`）→ 编写会话按单最小修复并送审 `<next-rc>`**：
  ```text
  <project> <version>-<rc> 裁决单已确认：<abs-decision-path>。请按 builder-workflow 流程 B 仅执行裁决单第 3 节修复清单（遵守修复阶梯、行数上限与单根因单测试预算），清理构建目录后运行 defense-metrics.sh <abs-repo-path> <prev-tag> 刷新 <abs-builder-handoff-path> 并冻结工作区，再按阶段 R 生成复签提示词 <abs-next-prompt-path>（原型、门禁档位与验收项按裁决单第 5 节原样写入）。
  ```
- **裁决 `PASS` → 编写会话冻结源码并准备发布物料**：
  ```text
  <project> <version>-<rc> 裁决单 <abs-decision-path> 已同意放行发布。请立即冻结业务源码与测试，仅执行纯机械升版至 <version>，按 github-release-prep 在 /tmp/<project>-<version>-release/ 预备发布物料与精简中文 Release Notes，运行 capture-fingerprint.sh 核验卫生并刷新 <abs-builder-handoff-path>，输出终端发布命令与版本复盘指令。
  ```
- **`rc3` 触发 3 轮硬上限 → 编写会话执行拍板的三选一方案**：
  ```text
  <project> <version>-rc3 裁决单 <abs-decision-path> 已拍板停止条件方案：<接受剩余风险作为已知限制写入 Release Notes 并冻结准备发布 / 回退指定机制后做最小验证 / 本版暂缓发布>。请严格按确认范围执行并刷新 <abs-builder-handoff-path>。
  ```
- **编写侧申请第 4 级新增机制或超改动软上限（编写暂停 → 裁决审定 → 审批回执）**：
  - *报批请求（发给裁决）*：
    ```text
    编写侧在 <project> <version> 执行中暂停并申请第 4 级机制/超上限审批：拟在 <模块> 新增 <机制>（触发场景：<M/R 场景>；0-3 级尤其失败即关闭不够的原因：<技术事实>；预估净增生产/测试代码：<行数>）。请结合 <abs-risk-contract-path> 与“第 2 级失败即关闭”对比行数与维护风险，给出推荐供我拍板。
    ```
  - *审批回执（发回编写）*：
    ```text
    <project> <version> 第 4 级机制/超上限申请已拍板：<批准按上限 <行数> 行实施（已登记至风险契约第 6 节） / 驳回新增机制，改按第 2 级失败即关闭实现>。边界约束：<一句话说明>。请继续执行并刷新 <abs-builder-handoff-path>。
    ```

---

## 4. 发版后复盘与下一版本启动

- **正式发版完成 → 裁决会话执行五分钟复盘**（编写在 `github-release-prep` 末尾附带输出）：
  ```text
  <project> <version> 已完成发布。请读取风险契约 <abs-risk-contract-path> 与本版 rc 记录，运行 defense-metrics.sh <abs-repo-path> <prev-tag>，按 arbiter-workflow 流程 D 完成五问复盘，将结论更新至风险契约（跑 lint-handoff.sh 校验），并给出下一版本范围推荐供我确认。
  ```
- **复盘确认下一版本（或流程 C 分批瘦身）→ 编写会话开工**：
  ```text
  <project> <next-version> 实施范围已在风险契约 <abs-risk-contract-path> 确认：<简述本版目标或流程 C 第 1/2/3 批瘦身范围及不做边界>。请读取风险契约与 <abs-builder-handoff-path>，按 builder-workflow 在预算内推进实现，完成后在 /tmp 沙盒跑通门禁并生成 <next-version>-rc1 评审提示词。
  ```

---

## 5. 中途 `/compact` 上下文恢复

- **编写会话恢复**（日常编码与修复阶段；立项未写码阶段只读 `<abs-blueprint-path>` 与 `builder-workflow/SKILL.md`）：
  ```text
  你是 <project> 的编写 Agent。请依次读取 <abs-builder-handoff-path>、<abs-blueprint-path> 与 <abs-risk-contract-path> 恢复项目上下文；先用三句话复述当前工作树状态、核心避坑约束与紧接下一步，再继续推进：<具体下一步动作>。
  ```
- **裁决会话恢复**（直接凭唯一活文档 `<project>-risk-contract.md` 秒级恢复）：
  ```text
  你是 <project> 的裁决 Agent（业务仓库 <abs-repo-path> 源码绝对只读）。请读取 <abs-risk-contract-path> 与 <abs-workflow-home>/arbiter/skills/arbiter-workflow/SKILL.md 恢复裁决上下文；先用三句话复述当前候选轮次进度、机制观察账与紧接下一个决策点。
  ```
