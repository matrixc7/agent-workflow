# 编写 Agent（Builder）技能安装与兜底开场卡

> 编写会话每个项目一个、长期复用，负责前期技术取证与多轮方案推敲、代码实现、按已确认裁决单修复、组装独立评审提示词以及准备发布物料。日常流转与上下文压缩（`/compact`）时，Agent 会自动输出填好真实绝对路径的恢复指令或下一棒交接指令，本文件仅用于首次安装技能或裸工具兜底。

## 1. 纯技能复制安装（全宿主工具统一，无需插件包装）

将 `skills/` 下的三个编写技能直接复制到编写工具的技能目录（更新 `~/agent-workflow` 仓库后，重新执行相同 `cp -r` 命令即可覆盖刷新）：

```bash
# Antigravity：
mkdir -p ~/.gemini/config/skills
cp -r ~/agent-workflow/builder/skills/* ~/.gemini/config/skills/

# Claude Code（若使用 Claude Code 担任编写端）：
mkdir -p ~/.claude/skills
cp -r ~/agent-workflow/builder/skills/* ~/.claude/skills/

# Codex CLI（若使用 Codex CLI 担任编写端）：
mkdir -p ~/.codex/skills
cp -r ~/agent-workflow/builder/skills/* ~/.codex/skills/
```

工作区常驻守则（[`../shared/AGENTS.md`](../shared/AGENTS.md)）不在宿主机全局配置，而是在具体业务项目敲定目录后按 [`../shared/workflow-directory.md`](../shared/workflow-directory.md) 第 3.1 节复制到该业务仓库根目录（或按存量工程并存方式放置）并写入 `.git/info/exclude`。

## 2. 兜底开场与 `/compact` 后恢复指令模板

- **从 `<project>-builder-handoff.md` 恢复上下文**（平时直接复制 Agent 存档时生成的真实路径代码块即可）：
  ```text
  请依次读取 <abs-repo-path>/.workflow/<project>-builder-handoff.md、<project>-blueprint.md 与 <project>-risk-contract.md（如已定稿）恢复项目上下文；先用三句话复述当前工作树状态、核心避坑约束与紧接下一步，再继续推进。
  ```
- **不支持本地技能与工作区规则的裸工具冷启动**：
  ```text
  你是 <project> 的编写 Agent，请依次读取并遵守：
  1. 工作区守则：/home/<user>/agent-workflow/shared/AGENTS.md
  2. 编写侧技能与细则：/home/<user>/agent-workflow/builder/skills/builder-defense/SKILL.md 及同目录 references/builder-discipline.md
  3. 架构蓝图与编写交接（如已存在）：<abs-repo-path>/.workflow/<project>-blueprint.md、<project>-builder-handoff.md
  4. 项目风险契约（如已定稿）：<abs-repo-path>/.workflow/<project>-risk-contract.md
  需要生成评审提示词时读取 /home/<user>/agent-workflow/builder/skills/review-handoff/SKILL.md。请先用三句话复述项目状态与下一步。
  ```

## 3. 新项目探索讨论与中途存档常用话术

- **立项多轮探索开局**：无需固定句式，直接给出参考项目、目标想法并说明“先做详细的只读取证与方案推敲，确定策略后再下手”即可。
- **中途上下文不足准备 `/compact`**：`当前上下文接近上限，请按 builder-defense 交接规范将已核验事实、已拍板决策与下一步更新到交接文档，并输出压缩后的恢复指令。`
