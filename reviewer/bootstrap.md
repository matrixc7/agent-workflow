# 评审 Agent（Reviewer）会话说明

> 评审 Agent 所在的宿主工具（Harness）**保持零配置**：无需安装任何技能目录或全局规则。评审会话**每轮新开**，不复用，不继承编写或裁决会话的任何上下文，因此也不需要维护跨会话交接台账。

## 1. 启动与收工流转

1. **启动**：新建干净会话（工作区设为能同时读取受审仓库与 `~/agent-workflow` 的上层目录，通常为主目录 `~`），直接原样粘贴编写 Agent 通过 `review-handoff` 在回复末尾生成的单行交接指令。评审 Agent 启动后会按绝对路径读取：
   - 本目录的评审执行纪律：[`reviewer-discipline.md`](./reviewer-discipline.md)
   - 公共目录的现实性分级标准：[`../shared/realism-and-disposition.md`](../shared/realism-and-disposition.md)
   - 受审仓库内的本轮提示词 `<project>-<version>-r<N>-prompt.md` 与已定稿 `<project>-risk-contract.md`
2. **收工接力**：评审 Agent 写完报告 `<project>-<version>-r<N>-report.md` 并核验零漂移后，会在回复末尾自动输出发往**裁决会话**的分诊交接指令块，维护者直接复制粘贴给裁决会话即可。

## 2. 评审工具强制只读、无法写入受审仓库时

部分沙盒化评审工具会将仓库挂为只读，此时报告会按提示词兜底规则改存至 `/tmp/<project>-<version>-r<N>-report.md`。评审方会在回复末尾先附一行 `cp /tmp/<project>-<version>-r<N>-report.md <repo>/.workflow/rounds/` 终端命令，再附裁决会话指令。

## 3. 评审中途提问时的统一回复

```text
按提示词和纪律文件自行判断；无法安全执行的标为未验证，不扩大权限。
```
