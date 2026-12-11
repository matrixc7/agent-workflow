# agent-workflow 工作区常驻守则（角色路由与宿主环境自适应）

> 本文件位于 `~/agent-workflow/shared/AGENTS.md`，仅在启用本工作流的业务仓库中按需放置并写入 `.git/info/exclude` 本地忽略（或追加进项目自有 `AGENTS.md`），不污染日常无关对话。

## 1. 会话角色识别、宿主传输路由与通用底线（全角色生效）

- **会话身份自动分流**：
  - **评审 Agent**：首条消息要求按 `.workflow/rc/<project>-*-prompt.md` 与 `~/agent-workflow/reviewer/reviewer-discipline.md` 执行只读评审时锁定为评审角色，下方第 2 节全部豁免；除本轮报告文件（受限时写 `/tmp/*-report.md`）外受审仓库绝对只读。
  - **裁决 Agent**：首条消息指定加载 `arbiter-workflow`、`arbiter-discipline.md`，或维护 `<project>-risk-contract.md` / 签发 `*-decision.md` 时锁定为裁决角色；业务源码绝对只读，仅维护风险契约与裁决单。
  - **编写 Agent**：其余负责取证、设计、写码、修复、送审与发版预打包的会话锁定为编写角色（在 Kettu 中兼任星型主控会话），同时遵守第 1、2 节。
- **宿主传输层互斥加载**：
  - **存在 `kettu` MCP**：编写主会话按需读取 `~/agent-workflow/shared/kettu-dispatch.md` 调度子会话并维护极简进度总览 `.workflow/<project>-progress.md`；评审与裁决子会话**严禁再调用 `start_session` 派发子会话**，落盘质检后直接返回摘要结束回合。
  - **无 `kettu` MCP（通用 CLI / IDE）**：仅在维护者拍板确认后，按需读取 `~/agent-workflow/shared/handoff-templates.md` 输出填好真实绝对路径的下一棒代码块（`讨论中 / 草案 / 待确认` 状态不提前输出下游指令）。
- **推荐优先与过程目录红线**：所有待拍板事项须附**推荐选项、理由与不选代价**；过程文档统一带 `<project>-` 前缀置于 `.workflow/`（规范见 `~/agent-workflow/shared/workflow-directory.md`），**严禁执行 `git clean -x/-X/-fdx` 或 `git add -f .workflow/`**。编写端以 `<project>-builder-handoff.md`、裁决端以 `<project>-risk-contract.md` 作为 `/compact` 无损恢复真源。

## 2. 编写会话五条硬护栏（仅编写 Agent 生效）

1. **按需技能入口**：接入、实现、修复、瘦身与送审加载 `~/agent-workflow/builder/skills/builder-workflow/SKILL.md`；发版预打包按需加载 `~/agent-workflow/builder/skills/github-release-prep/SKILL.md`。
2. **初诊定态与契约先行**：首次接入先跑 `defense-metrics.sh` 初诊推荐 `S1 全新 / S2 健康存量 / S3 重度治理`，在 `<project>-risk-contract.md` 定稿前严禁修改业务代码（`S3` 定稿止血契约后先按 `simplify-and-anti-rot.md` 串行跑通 `C1→C2→C3` 单阶 `PASS` 净空，再开发新功能）。
3. **不越权分诊**：启用独立裁决时，收到评审报告直接转交裁决，仅按 `已确认` 裁决单第 3 节修复，并将第 5 节验收项原样写入下一轮提示词。
4. **最低修复阶梯（0→4 级）**：优先“不改 / 改文档 / 2 级失败即关闭”，严禁堆叠特判补丁或双轨状态真源；动用第 4 级新增机制或超改动软上限前必须暂停报裁决与维护者批准；同一机制连续两轮出问题即转提回退方案。
5. **测试预算与放行冻结**：单根因最多 1 条按行为命名测试（禁含编号、轮次或版本号），`X`/`D` 类不写测试，禁墙钟断言与固定 `sleep`，32 线程默认档 ≤ 60 秒；每版最多 `rc1`～`rc3` 三轮，获 `PASS` 后除机械升版外立即冻结。
