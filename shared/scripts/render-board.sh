#!/usr/bin/env bash
# render-board.sh — 纯只读解析业务仓库 .workflow/ 过程文档与实时防御度量，生成零上下文占用的本地单文件静态进度看板 .workflow/<project>-board.html。
# 用法：
#   bash render-board.sh <abs-repo-path> [<project>]
# 说明：
#   - 对受审业务代码与 Git 索引全程只读（GIT_OPTIONAL_LOCKS=0），仅在已被本地忽略的 <abs-repo-path>/.workflow/ 内生成 <project>-board.html。
#   - 零外部网络请求、零第三方依赖，自适应系统深浅色主题，供维护者在浏览器中一屏纵览进度、待拍板事项、候选时间线与风险契约台账。
# 退出码：
#   0 = 看板生成成功（标准输出打印 BOARD_HTML 路径）
#   2 = 参数缺失、目标不是目录或尚未初始化 .workflow/
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <abs-repo-path> [<project>]" >&2
  exit 2
fi

if [ ! -d "$1" ]; then
  echo "ERROR: Directory does not exist: $1" >&2
  exit 2
fi

REPO="$(cd "$1" && pwd -P)"
WF="$REPO/.workflow"
PROJECT_ARG="${2:-}"

if [ ! -d "$WF" ]; then
  echo "ERROR: Workflow directory not found: $WF" >&2
  exit 2
fi

export GIT_OPTIONAL_LOCKS=0
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
METRICS_RAW="$(bash "$SCRIPT_DIR/defense-metrics.sh" "$REPO" 2>/dev/null || true)"

python3 - "$REPO" "$WF" "$PROJECT_ARG" "$METRICS_RAW" <<'PY'
import datetime
import glob
import html
import os
import re
import subprocess
import sys

repo, wf, proj_arg, metrics_raw = sys.argv[1:5]


def detect_project():
    if proj_arg:
        return proj_arg
    for suffix in ("-risk-contract.md", "-builder-handoff.md", "-blueprint.md"):
        hits = sorted(glob.glob(os.path.join(wf, f"*{suffix}")))
        if hits:
            base = os.path.basename(hits[0])
            return base[: -len(suffix)]
    return os.path.basename(repo)


project = detect_project()


def read_opt(path):
    if path and os.path.isfile(path):
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    return ""


def git_info():
    env = dict(os.environ, GIT_OPTIONAL_LOCKS="0")
    try:
        head = subprocess.check_output(
            ["git", "-C", repo, "rev-parse", "--short", "HEAD"],
            env=env,
            stderr=subprocess.DEVNULL,
        ).decode().strip()
    except Exception:
        head = "unborn"
    try:
        branch = subprocess.check_output(
            ["git", "-C", repo, "rev-parse", "--abbrev-ref", "HEAD"],
            env=env,
            stderr=subprocess.DEVNULL,
        ).decode().strip()
    except Exception:
        branch = "-"
    try:
        dirty = len(
            [
                l
                for l in subprocess.check_output(
                    ["git", "-C", repo, "status", "--porcelain", "-uall"],
                    env=env,
                    stderr=subprocess.DEVNULL,
                )
                .decode(errors="replace")
                .splitlines()
                if l.strip()
            ]
        )
    except Exception:
        dirty = 0
    return head, branch, dirty


def parse_metrics(raw):
    out = {}
    for line in raw.splitlines():
        if "=" in line and not line.startswith("#") and "dirty_files=" not in line:
            k, v = line.split("=", 1)
            out[k.strip()] = v.strip()
    return out


def inline_md(text):
    esc = html.escape(text)
    esc = re.sub(r"`([^`]+)`", r"<code>\1</code>", esc)
    esc = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", esc)
    return esc


def md_to_html(md_text):
    if not md_text.strip():
        return '<p class="muted">暂无记录</p>'
    lines = md_text.splitlines()
    out = []
    i = 0
    in_ul = False
    in_ol = False

    def close_lists():
        nonlocal in_ul, in_ol
        if in_ul:
            out.append("</ul>")
            in_ul = False
        if in_ol:
            out.append("</ol>")
            in_ol = False

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        if not stripped:
            close_lists()
            i += 1
            continue
        if stripped.startswith("```"):
            close_lists()
            code_buf = []
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                code_buf.append(html.escape(lines[i]))
                i += 1
            i += 1
            out.append("<pre><code>" + "\n".join(code_buf) + "</code></pre>")
            continue
        if stripped.startswith("|") and i + 1 < len(lines) and re.match(r"^\|\s*[:\-]+", lines[i + 1].strip()):
            close_lists()
            headers = [c.strip() for c in stripped.strip("|").split("|")]
            i += 2
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1
            out.append('<div class="table-wrap"><table><thead><tr>')
            for h in headers:
                out.append(f"<th>{inline_md(h)}</th>")
            out.append("</tr></thead><tbody>")
            for r in rows:
                out.append("<tr>")
                for idx in range(len(headers)):
                    cell = r[idx] if idx < len(r) else ""
                    out.append(f"<td>{inline_md(cell)}</td>")
                out.append("</tr>")
            out.append("</tbody></table></div>")
            continue
        m_h = re.match(r"^(#{2,4})\s+(.*)$", stripped)
        if m_h:
            close_lists()
            lvl = min(len(m_h.group(1)) + 1, 5)
            out.append(f"<h{lvl}>{inline_md(m_h.group(2))}</h{lvl}>")
            i += 1
            continue
        if stripped.startswith(">"):
            close_lists()
            q = stripped.lstrip(">").strip()
            out.append(f"<blockquote>{inline_md(q)}</blockquote>")
            i += 1
            continue
        m_ul = re.match(r"^[-*]\s+(.*)$", stripped)
        if m_ul:
            if in_ol:
                out.append("</ol>")
                in_ol = False
            if not in_ul:
                out.append("<ul>")
                in_ul = True
            out.append(f"<li>{inline_md(m_ul.group(1))}</li>")
            i += 1
            continue
        m_ol = re.match(r"^\d+\.\s+(.*)$", stripped)
        if m_ol:
            if in_ul:
                out.append("</ul>")
                in_ul = False
            if not in_ol:
                out.append("<ol>")
                in_ol = True
            out.append(f"<li>{inline_md(m_ol.group(1))}</li>")
            i += 1
            continue
        close_lists()
        out.append(f"<p>{inline_md(stripped)}</p>")
        i += 1

    close_lists()
    return "\n".join(out)


def split_sections(md_text):
    header_lines = []
    sections = []
    cur_title = None
    cur_buf = []
    for line in md_text.splitlines():
        m = re.match(r"^##\s+(.*)$", line.strip())
        if m:
            if cur_title is not None:
                sections.append((cur_title, "\n".join(cur_buf).strip()))
            cur_title = m.group(1).strip()
            cur_buf = []
        else:
            if cur_title is None:
                header_lines.append(line)
            else:
                cur_buf.append(line)
    if cur_title is not None:
        sections.append((cur_title, "\n".join(cur_buf).strip()))
    return "\n".join(header_lines).strip(), sections


def extract_bullet(text, key):
    m = re.search(rf"^-\s*{re.escape(key)}：\s*(.+)$", text, re.M)
    return m.group(1).strip() if m else ""


def badge_html(label):
    clean = label.strip("` ")
    tone = "neutral"
    if any(k in clean for k in ("草案", "待确认", "待审", "讨论", "S3")):
        tone = "warn"
    elif any(k in clean for k in ("PASS", "已定稿", "已确认", "同意", "S1", "S2")):
        tone = "ok"
    elif any(k in clean for k in ("HOLD", "阻断", "三选一")):
        tone = "danger"
    return f'<span class="badge {tone}">{html.escape(clean or "未记录")}</span>'


contract_path = os.path.join(wf, f"{project}-risk-contract.md")
handoff_path = os.path.join(wf, f"{project}-builder-handoff.md")
blueprint_path = os.path.join(wf, f"{project}-blueprint.md")

contract_md = read_opt(contract_path)
handoff_md = read_opt(handoff_path)
blueprint_md = read_opt(blueprint_path)

contract_hdr, contract_secs = split_sections(contract_md) if contract_md else ("", [])
handoff_hdr, handoff_secs = split_sections(handoff_md) if handoff_md else ("", [])

contract_status = extract_bullet(contract_hdr, "状态") or ("未创建" if not contract_md else "未知")
contract_track = extract_bullet(contract_hdr, "基线状态与轨道")
contract_progress = extract_bullet(contract_hdr, "当前进度") or "未记录"
builder_stage = extract_bullet(handoff_hdr, "当前阶段") or (extract_bullet(blueprint_md, "状态") or "初始化 / 取证阶段")
next_step = extract_bullet(handoff_md, "紧接下一步")

# Scan .workflow/rc/
rc_dir = os.path.join(wf, "rc")
rounds = {}
if os.path.isdir(rc_dir):
    prefix = f"{project}-"
    for fpath in sorted(glob.glob(os.path.join(rc_dir, "*.md"))):
        fname = os.path.basename(fpath)
        if not fname.startswith(prefix):
            continue
        rest = fname[len(prefix) :]
        for kind in ("prompt", "report", "decision"):
            suf = f"-{kind}.md"
            if rest.endswith(suf):
                key = rest[: -len(suf)]
                rounds.setdefault(key, {})[kind] = fpath


def round_sort_key(k):
    m_simp = re.match(r"^v?(\d+)\.(\d+)\.(\d+)-simplify(?:-l([123]))?$", k)
    if m_simp:
        maj, mi, pa, layer = m_simp.groups()
        return (int(maj), int(mi), int(pa), int(layer or 0), 0, k)
    m_crc = re.match(r"^v?(\d+)\.(\d+)\.(\d+)-c([123])-rc(\d+)$", k)
    if m_crc:
        maj, mi, pa, cn, rcn = m_crc.groups()
        return (int(maj), int(mi), int(pa), int(cn), int(rcn), k)
    m_rc = re.match(r"^v?(\d+)\.(\d+)\.(\d+)-rc(\d+)$", k)
    if m_rc:
        maj, mi, pa, rcn = m_rc.groups()
        return (int(maj), int(mi), int(pa), 9, int(rcn), k)
    return (0, 0, 0, 0, 0, k)


sorted_round_keys = sorted(rounds.keys(), key=round_sort_key, reverse=True)

pending_blocks = []
if "草案" in contract_status:
    pending_blocks.append(
        (
            f"风险契约待定稿（{contract_status}）",
            contract_path,
            "请审阅下方风险契约草案的承诺边界、明确不防清单与棘轮预算，在主对话回复确认或调整点。",
        )
    )

round_cards_html = []
for idx, rkey in enumerate(sorted_round_keys):
    info = rounds[rkey]
    dec_md = read_opt(info.get("decision", ""))
    rep_md = read_opt(info.get("report", ""))
    dec_hdr, dec_secs = split_sections(dec_md) if dec_md else ("", [])
    dec_status = extract_bullet(dec_hdr, "状态") if dec_md else ""
    arb_verdict = extract_bullet(dec_md, "裁决结论") if dec_md else ""
    rev_verdict = extract_bullet(dec_md, "评审结论") if dec_md else ""
    if not rev_verdict and rep_md:
        m_rv = re.search(r"\b(PASS|HOLD)\b", rep_md)
        rev_verdict = m_rv.group(1) if m_rv else "已出报告"
    if "simplify" in rkey and not arb_verdict:
        arb_verdict = "定靶盘点"

    sec_map = {t: body for t, body in dec_secs}
    sec6 = next((b for t, b in dec_secs if t.startswith("6.")), "")
    if dec_md and "待确认" in dec_status:
        pending_blocks.append(
            (
                f"{rkey} 裁决单待拍板（裁决结论：{arb_verdict or '待核'}）",
                info["decision"],
                sec6 or "请审阅本轮分诊表与改动上限并在主对话回复确认。",
            )
        )

    links = []
    for k_label, k_id in (("提示词", "prompt"), ("评审报告", "report"), ("裁决单", "decision")):
        if k_id in info:
            p = html.escape(info[k_id])
            links.append(f'<a href="file://{p}">{k_label}</a>')
    links_html = " · ".join(links)

    body_parts = []
    if dec_md:
        for title, bcontent in dec_secs:
            if any(title.startswith(p) for p in ("1.", "2.", "3.", "6.")):
                body_parts.append(f"<h4>{html.escape(title)}</h4>" + md_to_html(bcontent))
    elif rep_md:
        preview = "\n".join(rep_md.splitlines()[:30])
        body_parts.append("<p class=\"muted\">评审报告已落盘，等待裁决分诊。</p>" + md_to_html(preview))
    else:
        body_parts.append("<p class=\"muted\">评审提示词已生成，等待评审子会话完成。</p>")

    open_attr = " open" if idx == 0 else ""
    badges = badge_html(arb_verdict or rev_verdict or "进行中")
    if dec_status:
        badges += " " + badge_html(dec_status)
    round_cards_html.append(
        f"""
        <details class="card round-card"{open_attr}>
          <summary>
            <span class="round-title"><code>{html.escape(rkey)}</code></span>
            <span class="round-meta">{badges} <span class="links">{links_html}</span></span>
          </summary>
          <div class="card-body">
            {''.join(body_parts)}
          </div>
        </details>
        """
    )

head_sha, branch, dirty_cnt = git_info()
m = parse_metrics(metrics_raw)
prod_loc = m.get("prod_loc", "-")
inline_loc = int(m.get("inline_test_loc", "0") or 0)
integ_loc = int(m.get("integration_test_loc", "0") or 0)
test_loc = str(inline_loc + integ_loc) if prod_loc != "-" else "-"
ratio = m.get("test_to_prod_ratio", "-")
bad_tests = m.get("audit_or_version_named_tests", "-")
unsafe_cnt = m.get("unsafe_tokens", "-")

if pending_blocks:
    p_items = []
    for p_title, p_file, p_md in pending_blocks:
        p_items.append(
            f'<div class="pending-item"><div class="pending-head"><strong>{html.escape(p_title)}</strong> '
            f'<a href="file://{html.escape(p_file)}">{html.escape(os.path.basename(p_file))}</a></div>'
            f'{md_to_html(p_md)}</div>'
        )
    pending_html = f'<section class="banner pending"><h2>待维护者拍板事项</h2>{"".join(p_items)}</section>'
else:
    nxt = inline_md(next_step) if next_step else "当前无挂起拍板单，按当前阶段推进。"
    pending_html = f'<section class="banner clear"><strong>当前无挂起待确认单</strong> · 紧接下一步：{nxt}</section>'

contract_cards = []
for title, bcontent in contract_secs:
    contract_cards.append(f'<div class="subsec"><h4>{html.escape(title)}</h4>{md_to_html(bcontent)}</div>')

handoff_cards = []
for title, bcontent in handoff_secs:
    handoff_cards.append(f'<div class="subsec"><h4>{html.escape(title)}</h4>{md_to_html(bcontent)}</div>')

now_str = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
doc_links = []
for lbl, pth in (("架构蓝图", blueprint_path), ("风险契约", contract_path), ("编写台账", handoff_path)):
    if os.path.isfile(pth):
        doc_links.append(f'<a href="file://{html.escape(pth)}">{lbl}</a>')

page = f"""<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>board: {html.escape(project)}</title>
<style>
:root {{
  --bg: #f6f7f9; --surface: #ffffff; --subtle: #eef1f5; --text: #181c24;
  --muted: #5c6470; --border: #d8dee6; --accent: #1d5bbf;
  --ok-bg: #e6f6ec; --ok-fg: #146c38; --warn-bg: #fff4df; --warn-fg: #945800;
  --danger-bg: #fdeaea; --danger-fg: #b42318;
}}
@media (prefers-color-scheme: dark) {{
  :root {{
    --bg: #111317; --surface: #191c22; --subtle: #22262f; --text: #e8ecf2;
    --muted: #9aa3b2; --border: #2d3340; --accent: #6ea8fe;
    --ok-bg: #123321; --ok-fg: #6ce9a6; --warn-bg: #38280c; --warn-fg: #fec84b;
    --danger-bg: #3b1619; --danger-fg: #fda29b;
  }}
}}
* {{ box-sizing: border-box; }}
body {{
  margin: 0; padding: 24px; background: var(--bg); color: var(--text);
  font: 14px/1.6 -apple-system, BlinkMacSystemFont, "Segoe UI", "Noto Sans CJK SC", sans-serif;
}}
.wrap {{ max-width: 1180px; margin: 0 auto; display: flex; flex-direction: column; gap: 16px; }}
header {{
  background: var(--surface); border: 1px solid var(--border); border-radius: 10px;
  padding: 16px 20px; display: flex; flex-wrap: wrap; justify-content: space-between; gap: 12px; align-items: center;
}}
h1 {{ margin: 0; font-size: 20px; display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }}
h2 {{ margin: 0 0 10px; font-size: 16px; }}
h3, h4, h5 {{ margin: 12px 0 6px; font-size: 14px; }}
p, ul, ol {{ margin: 6px 0; }}
ul, ol {{ padding-left: 20px; }}
a {{ color: var(--accent); text-decoration: none; }}
a:hover {{ text-decoration: underline; }}
code {{
  font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
  background: var(--subtle); padding: 1px 5px; border-radius: 4px; font-size: 12.5px;
}}
pre {{ background: var(--subtle); padding: 10px 12px; border-radius: 6px; overflow-x: auto; }}
pre code {{ background: none; padding: 0; }}
.meta-line {{ color: var(--muted); font-size: 12.5px; display: flex; gap: 14px; flex-wrap: wrap; }}
.badge {{
  display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 12px; font-weight: 600;
  background: var(--subtle); color: var(--muted);
}}
.badge.ok {{ background: var(--ok-bg); color: var(--ok-fg); }}
.badge.warn {{ background: var(--warn-bg); color: var(--warn-fg); }}
.badge.danger {{ background: var(--danger-bg); color: var(--danger-fg); }}
.metrics {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 10px; }}
.metric {{
  background: var(--surface); border: 1px solid var(--border); border-radius: 8px; padding: 10px 14px;
}}
.metric .lbl {{ color: var(--muted); font-size: 12px; }}
.metric .val {{ font-size: 18px; font-weight: 700; font-family: ui-monospace, monospace; margin-top: 2px; }}
.banner {{ border-radius: 10px; padding: 14px 18px; border: 1px solid var(--border); }}
.banner.pending {{ background: var(--warn-bg); border-color: var(--warn-fg); }}
.banner.clear {{ background: var(--surface); }}
.pending-item + .pending-item {{ margin-top: 12px; padding-top: 12px; border-top: 1px dashed var(--border); }}
.pending-head {{ display: flex; justify-content: space-between; gap: 8px; flex-wrap: wrap; margin-bottom: 4px; }}
.grid-2 {{ display: grid; grid-template-columns: 1.35fr 1fr; gap: 16px; align-items: start; }}
@media (max-width: 900px) {{ .grid-2 {{ grid-template-columns: 1fr; }} }}
.card {{ background: var(--surface); border: 1px solid var(--border); border-radius: 10px; overflow: hidden; }}
.card > summary {{
  cursor: pointer; padding: 12px 16px; font-weight: 600; display: flex;
  justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; background: var(--surface);
}}
.card-body {{ padding: 0 16px 14px; border-top: 1px solid var(--border); }}
.round-card + .round-card {{ margin-top: 10px; }}
.round-meta {{ display: flex; align-items: center; gap: 8px; font-weight: 400; font-size: 12.5px; }}
.subsec + .subsec {{ margin-top: 12px; padding-top: 10px; border-top: 1px solid var(--border); }}
.table-wrap {{ overflow-x: auto; margin: 8px 0; }}
table {{ width: 100%; border-collapse: collapse; font-size: 13px; }}
th, td {{ border: 1px solid var(--border); padding: 6px 9px; text-align: left; vertical-align: top; }}
th {{ background: var(--subtle); font-weight: 600; }}
.muted {{ color: var(--muted); }}
blockquote {{ margin: 6px 0; padding: 4px 10px; border-left: 3px solid var(--border); color: var(--muted); }}
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div>
      <h1>{html.escape(project)} 进度与比例防御看板 {badge_html(contract_status)} {badge_html(contract_track) if contract_track else ''} {badge_html(builder_stage)}</h1>
      <div class="meta-line">
        <span>当前进度：{inline_md(contract_progress)}</span>
        <span>Git：<code>{html.escape(branch)}@{html.escape(head_sha)}</code>（工作树变更 {dirty_cnt} 项）</span>
        <span>文档：{' · '.join(doc_links) if doc_links else '暂无'}</span>
      </div>
    </div>
    <div class="meta-line">刷新时间：{now_str}</div>
  </header>

  <section class="metrics">
    <div class="metric"><div class="lbl">生产代码行数</div><div class="val">{html.escape(prod_loc)}</div></div>
    <div class="metric"><div class="lbl">测试代码行数</div><div class="val">{html.escape(test_loc)}</div></div>
    <div class="metric"><div class="lbl">测试 / 生产比</div><div class="val">{html.escape(ratio)}</div></div>
    <div class="metric"><div class="lbl">违规编号测试数</div><div class="val">{html.escape(bad_tests)}</div></div>
    <div class="metric"><div class="lbl">Rust unsafe 计数</div><div class="val">{html.escape(unsafe_cnt)}</div></div>
  </section>

  {pending_html}

  <div class="grid-2">
    <section>
      <h2>候选轮次与三层精简盘点（rc / simplify）</h2>
      {''.join(round_cards_html) if round_cards_html else '<div class="card"><div class="card-body"><p class="muted">尚无候选评审或精简盘点记录。</p></div></div>'}
    </section>

    <section style="display:flex;flex-direction:column;gap:12px;">
      <details class="card" open>
        <summary>风险契约与全局活台账</summary>
        <div class="card-body">
          {''.join(contract_cards) if contract_cards else '<p class="muted">尚未生成风险契约。</p>'}
        </div>
      </details>
      <details class="card" open>
        <summary>编写端动态交接台账</summary>
        <div class="card-body">
          {''.join(handoff_cards) if handoff_cards else '<p class="muted">尚未生成编写端交接台账。</p>'}
        </div>
      </details>
    </section>
  </div>
</div>
</body>
</html>
"""

out_path = os.path.join(wf, f"{project}-board.html")
tmp_path = out_path + ".tmp"
with open(tmp_path, "w", encoding="utf-8") as f:
    f.write(page)
os.replace(tmp_path, out_path)
print(f"BOARD_HTML: {out_path}")
PY
