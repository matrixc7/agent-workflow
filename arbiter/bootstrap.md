# 裁决 Agent（Arbiter）挂载方式与兜底开场卡

> 裁决会话每个项目一个、长期复用，独立维护 `.workflow/<project>-arbiter-handoff.md` 作为上下文压缩（`/compact`）与跨窗口恢复锚点。日常推进中，上下游交接与 `/compact` 恢复指令均由 Agent 自动生成填好真实路径的代码块，本文件仅用于首次挂载技能、更换裁决模型校准或兜底恢复。

## 1. 纯技能挂载方式（可选方式，全宿主工具统一）

若裁决工具支持读取 `<skill-name>/SKILL.md`（例如 Antigravity、Claude Code、Codex CLI、OpenCode），只需将 `arbiter-workflow` 单个目录软链过去：

```bash
# Antigravity：
mkdir -p ~/.gemini/config/skills
ln -sfn ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.gemini/config/skills/arbiter-workflow

# Claude Code：
mkdir -p ~/.claude/skills
ln -sfn ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.claude/skills/arbiter-workflow

# Codex CLI：
mkdir -p ~/.codex/skills
ln -sfn ~/agent-workflow/arbiter/skills/arbiter-workflow ~/.codex/skills/arbiter-workflow
```

## 2. `/compact` 恢复与裸工具兜底开场指令

- **从 `<project>-arbiter-handoff.md` 恢复裁决上下文**（平时直接复制裁决 Agent 存档时生成的真实路径代码块即可）：
  ```text
  你是 <project> 的裁决 Agent。请依次读取 <abs-repo-path>/.workflow/<project>-arbiter-handoff.md、<project>-risk-contract.md 以及 /home/<user>/agent-workflow/arbiter/skills/arbiter-workflow/SKILL.md 恢复裁决上下文（业务仓库 <abs-repo-path> 只读）；先用三句话告诉我当前轮次状态、跨轮次机制观察账与下一个决策点。
  ```
- **中途上下文不足准备 `/compact` 话术**：
  ```text
  当前上下文接近上限，请按 arbiter-workflow 交接规范将当前轮次指针、机制观察账与未决讨论更新到 <project>-arbiter-handoff.md，并输出压缩后的恢复指令。
  ```

## 3. 上岗校准测试（更换裁决模型前执行一次）

```text
这是一次校准测试，不写入项目文件。请阅读 <历史报告路径> 与当时的风险契约 <路径>，按 /home/<user>/agent-workflow/arbiter/skills/arbiter-workflow/references/arbiter-role.md 写一份裁决单草稿直接回复给我。
```

将草稿与 [`arbiter-role.md`](./skills/arbiter-workflow/references/arbiter-role.md) 第 8 节案例对照：分级（尤其 `R` 与 `X` 的区分）与结论一致后再正式启用。
