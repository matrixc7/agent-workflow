#!/usr/bin/env bash
# lint-handoff.sh — 对三类核心交接契约文档（risk-contract.md、*-decision.md、*-prompt.md）做只读防加码与脱敏机械质检。
# 用法：
#   bash lint-handoff.sh <abs-doc-path> [subtype]
#   - 按文件名或 subtype 自动识别文档种类：
#     * contract : 文件名为 *risk-contract*.md，或 subtype=contract
#     * decision : 文件名为 *-decision.md，或 subtype=decision
#     * prompt   : 文件名为 *-prompt.md，subtype ∈ rc-review | rc-signoff（若省略则按 *-[c1..3-]rc1- / *-[c1..3-]rc2..3- 自动推断；向后兼容旧原型名）
# 退出码：
#   0 = 通过（可能含 WARN，须人工逐条核实每条 WARN 是否有契约依据）
#   1 = 存在 FAIL，必须修改文档后重跑
set -euo pipefail

DOC="${1:?usage: lint-handoff.sh <abs-doc-path> [subtype]}"
SUB="${2:-}"

if [ ! -f "$DOC" ]; then
  echo "FAIL: 文件不存在: $DOC" >&2
  exit 1
fi

python3 - "$DOC" "$SUB" <<'PY'
import os
import pwd
import re
import sys

path = sys.argv[1]
sub = sys.argv[2].strip()
base = os.path.basename(path)

PROMPT_ARCHS = {
    "rc-review": 24000,
    "rc-signoff": 15000,
    # Backward-compatible legacy aliases
    "targeted-signoff": 8000,
    "round-signoff": 15000,
    "incremental-review": 20000,
    "full-audit": 26000,
    "simplify": 24000,
    "simplification-review": 26000,
}

if sub == "contract" or ("risk-contract" in base and not sub):
    kind = "contract"
    arch = "contract"
elif sub == "decision" or (base.endswith("-decision.md") and not sub):
    kind = "decision"
    arch = "decision"
else:
    kind = "prompt"
    if sub in PROMPT_ARCHS:
        arch = sub
    elif re.search(r"-rc1-prompt\.md$", base):
        arch = "rc-review"
    else:
        arch = "rc-signoff"

text = open(path, encoding="utf-8", errors="surrogateescape").read()
lines = text.splitlines()

fails = []
warns = []

def say_fail(msg):
    fails.append(msg)

def say_warn(msg):
    warns.append(msg)

# Helper: strip fenced code blocks for prose byte counting & prose checks
prose_lines = []
in_fence = False
fence_marker = ""
for lineno, line in enumerate(lines, 1):
    stripped = line.lstrip()
    m = re.match(r"^(`{3,}|~{3,})", stripped)
    if m:
        mk = m.group(1)
        if not in_fence:
            in_fence = True
            fence_marker = mk[0] * len(mk)
            continue
        elif stripped.startswith(fence_marker):
            in_fence = False
            fence_marker = ""
            continue
    if not in_fence:
        prose_lines.append((lineno, line))

prose_text = "\n".join(l for _, l in prose_lines)

# 1. 通用红线：中文全角感叹号、个人路径、真实邮箱、未替换模板占位符
if "\uff01" in text:
    hit = [str(i) for i, l in enumerate(lines, 1) if "\uff01" in l]
    say_fail(f"含中文全角感叹号 U+FF01（行 {', '.join(hit[:10])}）。")

HOME_RE = re.compile(r"/(?:home|Users)/([A-Za-z0-9._-]+)/")
ALLOWED_USERS = {"<user>", "<you>", "user", "ubuntu", "alice", "bob"}
# .workflow/ 交接文档为本机 git-ignored 内部过程文件，规程要求展开本机真实绝对路径；
# 放行当前宿主机操作者自身主目录用户名，仍严格拦截外部他人个人路径与真实邮箱。
for candidate_path in (os.path.expanduser("~") + "/", os.path.abspath(path), os.path.realpath(path)):
    for hm in HOME_RE.finditer(candidate_path):
        ALLOWED_USERS.add(hm.group(1))
try:
    ALLOWED_USERS.add(pwd.getpwuid(os.getuid()).pw_name)
except Exception:
    pass
EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})")
ALLOWED_DOMAINS = {"example.com", "example.org", "example.net"}

for lineno, line in enumerate(lines, 1):
    for m in HOME_RE.finditer(line):
        uname = m.group(1)
        if uname not in ALLOWED_USERS:
            say_fail(f"疑似非本机操作目录的个人路径 '/{uname}/'（行 {lineno}），请脱敏或改用占位符。")
    for m in EMAIL_RE.finditer(line):
        dom = m.group(1).lower()
        if dom not in ALLOWED_DOMAINS:
            say_fail(f"疑似非占位符邮箱 '@{dom}'（行 {lineno}），请替换为 alice@example.com 等。")

PLACEHOLDER_RE = re.compile(
    r"<(?!\!--)(?:"
    r"abs-[a-z0-9_-]+|prior-[a-z0-9_-]+|next-[a-z0-9_-]+|rc-(?:review|signoff)[^>\n]*|rc-[a-z0-9_-]+|round-[a-z0-9_-]+"
    r"|project|repo|repo_path|workspace-dir|version|ver|prev-ver|next-ver|tag|prev-tag"
    r"|rc|rcN|round|version/rc|version/round|SHA|40-char-sha|short-sha"
    r"|nproc|tmp-info|date|path|files|invariants|untracked-list|untracked-files"
    r"|Finding-ID|ID|report-file-name|SPDX|domain-name|skill-name|subpath"
    r"|decision-path|baseline-doc-paths|symbols/lines|main_session_id|arbiter_session_id|artifact_id|session_id|name"
    r"|(?:PASS|HOLD|P0/P1/P2|M/R/X/D|M/R)\b[^>\n]*"
    r"|[0-9]+(?:\.[0-9]+|-[0-9]+)?"
    r"|[^>\n]*[\u4e00-\u9fff][^>\n]*"
    r")>"
    r"|(?<![A-Za-z0-9_])(?:rc|r|c|C|l|L)<[Nn](?:\+1)?>"
    r"|(?<![A-Za-z0-9_])<(?:N|N\+1|K|M|U|B|N\+M)>"
    r"|\b(?:TODO|TBD)\b"
)
ph_hits = [f"{i}: {l.strip()[:80]}" for i, l in enumerate(lines, 1) if PLACEHOLDER_RE.search(l)]
if ph_hits:
    say_fail("存在未替换模板占位符：\n    " + "\n    ".join(ph_hits[:10]))

# 2. 通用防加码预警：全称承诺措辞
UNIV_RE = re.compile(
    r"无盲区|零盲区|全覆盖|100%|任意(?:时刻|步骤|窗口|尺寸|列宽|顺序)|任何情况|在任何|绝不|一律|全程|均拒绝|均不|所有分支|全部分支|全生命周期|无论[^，。]{0,30}(?:还是|均)"
)
EXEMPT_RE = re.compile(
    r"宿主机|沙盒|隔离|只读|Git 写|32 线程|-j [0-9]+|U\+FF01|隐私|脱敏|已接受风险|范围外|不改代码|不补测试|不阻断|不影响放行|不自行分诊|严禁|切勿"
)
XPAT_RE = re.compile(
    r"极窄|极矮|[0-9]{1,2}[x×][0-9]{1,2}\b|FIFO|符号链接|软链|同 ?UID|目录替换|身份失效|故障注入|持续注入|fsync 失败|SIGKILL|竞态|交错|ABA|非 UTF-8|时钟回拨|RLIMIT|损坏的?(?:日志|归档|JSON|凭据)"
)

# 3. 按文档种类专项检查
if kind == "contract":
    if re.search(r"状态：\s*草案\s*/\s*已定稿", text):
        say_fail("头部状态仍保留未选定的模板斜杠“草案 / 已定稿”。")
    elif re.search(r"状态：\s*草案", text):
        say_warn("当前风险契约状态仍为“草案”；维护者确认后请更新为“已定稿（日期）”再进入送审。")
    for label, pat in (
        ("必须守住的承诺", r"必须守住的承诺|范围内"),
        ("明确不防与不做的场景", r"明确不(?:防|做|考虑)|范围外"),
        ("预算", r"预算"),
    ):
        if not re.search(pat, text):
            say_fail(f"风险契约缺少必备章节“{label}”。")
    # 锁死固定 1～8 节当前态结构：禁止扩建第 9 节及以上或追加历史复盘章节
    contract_h2s = []
    for ln, line in prose_lines:
        mh2 = re.match(r"^##\s+(.+)$", line.strip())
        if mh2:
            h2_title = mh2.group(1).strip()
            contract_h2s.append((ln, h2_title))
            if re.match(r"^(?:9|[1-9][0-9]+)\.", h2_title) or re.search(r"复盘记录|收尾复盘|流程\s*D", h2_title):
                say_fail(f"风险契约严格固定为 1～8 节当前生效态快照，禁止扩建超纲或历史复盘章节（行 {ln}: '## {h2_title}'）。")
    if len(contract_h2s) > 8:
        say_fail(f"风险契约二级章节数为 {len(contract_h2s)}（上限 8 节），请保持模板 1～8 节固定结构并移除临时或历史过程章节。")
    # 重点扫描“必须守住的承诺”一节是否写进了全称大话
    m_in = re.search(r"##\s*\d*\.?\s*必须守住的承诺(.*?)(?:\n##\s|\Z)", text, re.S)
    scope_in = m_in.group(1) if m_in else text
    univ_hits = []
    for line in scope_in.splitlines():
        if UNIV_RE.search(line) and not EXEMPT_RE.search(line):
            univ_hits.append(line.strip())
    if univ_hits:
        say_warn("“必须守住的承诺”中发现全称承诺措辞（建议改为有边界的可感知结果）：\n    " + "\n    ".join(univ_hits[:15]))

elif kind == "decision":
    if re.search(r"状态：\s*待确认\s*/\s*已确认", text):
        say_fail("头部状态仍保留未选定的模板斜杠“待确认 / 已确认”。")
    elif re.search(r"状态：\s*待确认", text):
        say_warn("当前裁决单状态为“待确认”；维护者确认后请改为“已确认”再交编写会话执行。")

    is_pass = bool(re.search(r"裁决结论：\s*`?PASS`?", text))
    if not is_pass:
        for req in ("现实性", "改动上限"):
            if req not in text:
                say_fail(f"非 PASS 裁决单缺少“{req}”约束。")
    if re.search(r"-(?:rc|r)3-decision\.md$", base) and re.search(r"裁决结论：\s*`?HOLD`?", text):
        if not (re.search(r"接受.*风险|已知(?:限制|问题)", text) and "回退" in text and "推迟" in text):
            say_fail("第 3 个候选轮次（rc3）裁决仍为 HOLD，必须按轮数上限给出“接受剩余风险 / 回退 / 推迟”三选一方案。")

    # 重点扫描第 5 节“下一候选轮次评审要求”（兼容旧“下一轮评审”）验收项
    m_next = re.search(r"##\s*5\.\s*下一(?:候选)?轮次?评审[^\n]*(.*?)(?:\n##\s|\Z)", text, re.S)
    sec5 = m_next.group(1) if m_next else ""
    u5 = [l.strip() for l in sec5.splitlines() if UNIV_RE.search(l) and not EXEMPT_RE.search(l)]
    if u5:
        say_warn("裁决单第 5 节验收项含全称承诺措辞（原样写入下一轮提示词会引发加码，建议改为原始场景+正常对照）：\n    " + "\n    ".join(u5[:15]))
    x5 = [l.strip() for l in sec5.splitlines() if XPAT_RE.search(l)]
    if x5:
        say_warn("裁决单第 5 节验收项含极端场景/对抗矩阵关键词（须确认属于契约范围内承诺或原始触发场景）：\n    " + "\n    ".join(x5[:15]))

else:
    # kind == "prompt"
    body_bytes = len((prose_text + "\n").encode("utf-8", errors="surrogateescape"))
    limit = PROMPT_ARCHS[arch]
    if body_bytes > limit:
        say_fail(f"正文（不含代码块）{body_bytes} 字节，超过 {arch} 上限 {limit}。请删减复述性内容，只保留本轮销账项与门禁。")
    else:
        print(f"OK: 正文 {body_bytes}/{limit} 字节")

    if "风险契约" not in text:
        say_fail("缺少风险契约引用（应写明风险契约文件绝对路径，并声明契约外场景只记观察）。")
    if not re.search(r"P2[^。\n]{0,20}不(?:阻断|计入放行|影响放行)", text):
        say_fail("缺少“P2 不阻断放行”的结论规则。")
    if not re.search(r"现实性|M/R/X|`M`.*`R`.*`X`", text):
        say_fail("缺少现实性分级（M/R/X）要求。")
    if arch in ("rc-signoff", "round-signoff", "targeted-signoff"):
        if not re.search(r"未改动(?:代码|文件)[^。\n]{0,40}(?:仅|只)[^。\n]{0,20}(?:P0|主线|M/R)", text):
            say_warn("复签提示词建议写明“未改动代码上的新发现仅在 M/R 类 P0/P1 时报告”。")

    if "/.workflow/rc/" in text or "/.workflow/rounds/" in text:
        if "唯一允许写入" not in text:
            say_fail("报告位于仓库 .workflow/rc/，但提示词未声明“仓库内唯一允许写入的位置是本轮报告文件”。")
    else:
        say_warn("未检测到 .workflow/rc/ 报告路径；若项目已采用 .workflow/ 布局，请把提示词与报告放到 .workflow/rc/。")

    u_hits = [f"{ln}: {l.strip()[:90]}" for ln, l in prose_lines if UNIV_RE.search(l) and not EXEMPT_RE.search(l)]
    if u_hits:
        say_warn(f"发现 {len(u_hits)} 行全称承诺措辞（评审会逐字检验这些承诺）：\n    " + "\n    ".join(u_hits[:25]))

    x_hits = [f"{ln}: {l.strip()[:90]}" for ln, l in prose_lines if XPAT_RE.search(l)]
    if x_hits:
        say_warn(f"发现 {len(x_hits)} 行极端场景/对抗矩阵关键词（每条须对应契约范围内条目或本轮原始触发场景，否则删除）：\n    " + "\n    ".join(x_hits[:25]))

for f in fails:
    print(f"FAIL: {f}")
for w in warns:
    print(f"WARN: {w}")

print("---")
print(f"lint-handoff: kind={kind} subtype={arch} fail={len(fails)} warn={len(warns)}")
sys.exit(1 if fails else 0)
PY
