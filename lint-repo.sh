#!/usr/bin/env bash
# lint-repo.sh — 本仓库自身静态质检：Shell 语法与可执行位、无残留 plugin.json、SKILL.md frontmatter 与复制便携性、~/agent-workflow 路径存在性、Markdown 相对链接、中文全角感叹号、个人路径与邮箱脱敏。
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$REPO"

fail=0

# 1. Shell 脚本语法与可执行权限
while IFS= read -r shfile; do
  if ! bash -n "$shfile"; then
    echo "FAIL [syntax]: $shfile"
    fail=1
  fi
  if [ ! -x "$shfile" ]; then
    echo "FAIL [perm]:   $shfile is not executable (chmod +x)"
    fail=1
  fi
done < <(find . -name '*.sh' -not -path './.git/*' | sort)

# 2. 无残留 plugin.json、SKILL.md 校验、链接与路径校验、全角感叹号与隐私扫描
python3 - "$REPO" <<'PY' || fail=1
import glob
import os
import re
import sys

repo = sys.argv[1]
errors = []

# 2a. 确保已彻底去插件化（无残留 plugin.json）
for pjson in sorted(glob.glob(os.path.join(repo, "**", "plugin.json"), recursive=True)):
    if "/.git/" not in pjson:
        errors.append(f"FAIL [plugin]: unexpected plugin.json at {os.path.relpath(pjson, repo)}")

# 2b. 全部 SKILL.md frontmatter 校验（精确对齐 3 个技能目录，name 须与父目录一致，description 非空）
skill_dirs = []
skill_mds = sorted(glob.glob(os.path.join(repo, "*", "skills", "*", "SKILL.md")))
expected_rels = [
    os.path.normpath("arbiter/skills/arbiter-workflow/SKILL.md"),
    os.path.normpath("builder/skills/builder-workflow/SKILL.md"),
    os.path.normpath("builder/skills/github-release-prep/SKILL.md"),
]
actual_rels = [os.path.relpath(p, repo) for p in skill_mds]
if actual_rels != expected_rels:
    errors.append(f"FAIL [skill]: expected skills {expected_rels}, found {actual_rels}")
for skill_md in skill_mds:
    rel = os.path.relpath(skill_md, repo)
    sdir = os.path.dirname(skill_md)
    skill_dirs.append(os.path.normpath(sdir))
    parent = os.path.basename(sdir)
    text = open(skill_md, encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        errors.append(f"FAIL [skill]: {rel} missing YAML frontmatter")
        continue
    fm = m.group(1)
    nm = re.search(r"^name:\s*(\S+)\s*$", fm, re.M)
    if not nm or nm.group(1) != parent:
        errors.append(f"FAIL [skill]: {rel} frontmatter name must match folder '{parent}'")
    if not re.search(r"^description:\s*\S+", fm, re.M):
        errors.append(f"FAIL [skill]: {rel} missing non-empty description")

def strip_code(md_text):
    """Remove fenced code blocks and inline code spans so template placeholders aren't parsed as links."""
    out_lines = []
    in_fence = False
    fence_marker = ""
    for line in md_text.splitlines():
        stripped = line.lstrip()
        m = re.match(r"^(`{3,}|~{3,})", stripped)
        if m:
            marker = m.group(1)
            if not in_fence:
                in_fence = True
                fence_marker = marker[0] * len(marker)
                continue
            elif stripped.startswith(fence_marker[0] * len(fence_marker)):
                in_fence = False
                fence_marker = ""
                continue
        if not in_fence:
            cleaned = re.sub(r"(`+)([^`]*?)\1", "", line)
            out_lines.append(cleaned)
    return "\n".join(out_lines)

SKIP_SCHEMES = ("http://", "https://", "mailto:", "customization://", "conversation://", "file://", "#")
LINK_RE = re.compile(r"\[[^\]]+\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
HOME_RE = re.compile(r"/(?:home|Users)/([A-Za-z0-9._-]+)/")
ALLOWED_USERS = {"<user>", "<you>", "user", "ubuntu", "alice", "bob"}
EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@([A-Za-z0-9.-]+\.[A-Za-z]{2,})")
ALLOWED_DOMAINS = {"example.com", "example.org", "example.net"}
# Match literal ~/agent-workflow/<subpath> or /home/<placeholder>/agent-workflow/<subpath>
WF_PATH_RE = re.compile(r"(?:~|/(?:home|Users)/<[^>]+>)/agent-workflow/([A-Za-z0-9._/-]+)")

for root, dirs, files in os.walk(repo):
    dirs[:] = [d for d in dirs if d != ".git"]
    for fname in sorted(files):
        fpath = os.path.normpath(os.path.join(root, fname))
        rel = os.path.relpath(fpath, repo)
        if not fname.endswith((".md", ".sh", ".json")):
            continue
        text = open(fpath, encoding="utf-8", errors="surrogateescape").read()

        # Privacy & ~/agent-workflow/<subpath> existence check across text files
        for lineno, line in enumerate(text.splitlines(), 1):
            for m in HOME_RE.finditer(line):
                uname = m.group(1)
                if uname not in ALLOWED_USERS:
                    errors.append(f"FAIL [privacy]: personal path '/{uname}/' in {rel}:{lineno}")
            for m in EMAIL_RE.finditer(line):
                dom = m.group(1).lower()
                if dom not in ALLOWED_DOMAINS:
                    errors.append(f"FAIL [privacy]: non-placeholder email '@{dom}' in {rel}:{lineno}")
            for m in WF_PATH_RE.finditer(line):
                sub = m.group(1).rstrip(".,;:)")
                if not sub:
                    continue
                target_in_repo = os.path.normpath(os.path.join(repo, sub))
                if not os.path.exists(target_in_repo):
                    errors.append(f"FAIL [wf-path]: non-existent '~/agent-workflow/{sub}' in {rel}:{lineno}")

        if fname.endswith(".md"):
            if "\uff01" in text:
                for lineno, line in enumerate(text.splitlines(), 1):
                    if "\uff01" in line:
                        errors.append(f"FAIL [style]: fullwidth exclamation U+FF01 in {rel}:{lineno}")
            prose = strip_code(text)
            base_dir = os.path.dirname(fpath)
            enclosing_skill = next(
                (sd for sd in skill_dirs if fpath == sd or fpath.startswith(sd + os.sep)),
                None,
            )
            for m in LINK_RE.finditer(prose):
                target = m.group(1).strip("<>")
                if target.startswith(SKIP_SCHEMES) or target.startswith("<"):
                    continue
                path_part = target.split("#", 1)[0]
                if not path_part:
                    continue
                resolved = os.path.normpath(os.path.join(base_dir, path_part))
                if not os.path.exists(resolved):
                    errors.append(f"FAIL [link]: broken relative link in {rel} -> {target}")
                elif enclosing_skill and not (resolved == enclosing_skill or resolved.startswith(enclosing_skill + os.sep)):
                    errors.append(
                        f"FAIL [portable]: skill file {rel} has relative link '{target}' escaping skill directory (breaks cp -r)"
                    )

for err in errors:
    print(err)
sys.exit(1 if errors else 0)
PY

if [ "$fail" = 0 ]; then
  echo "lint-repo: OK"
else
  echo "lint-repo: FAIL"
  exit 1
fi
