#!/usr/bin/env bash
# defense-metrics.sh — 只读统计仓库的“生产代码 / 测试代码 / 防御膨胀”指标，用于比例防御的棘轮比较。
# 用法：
#   bash defense-metrics.sh <abs-repo-path> [baseline-ref]
# 支持语言：
#   - Rust：src 中 #[cfg(test)] 块计为内联测试，tests/ 计为集成测试，统计 unsafe。
#   - Python：tests/ 目录、test_*.py、*_test.py 计为测试。
#   - Go：*_test.go 计为测试。
#   - JS/TS：*.test.*、*.spec.*、__tests__/ 计为测试。
# 说明：
#   - 全程只读：GIT_OPTIONAL_LOCKS=0；基线版本通过 `git archive` 解包到 /tmp 临时目录统计，结束即删除。
#   - 跳过 .git、.workflow、target、node_modules、vendor、dist、build、.venv、venv、__pycache__。
#   - 输出可直接粘贴进风险契约、交接记录与评审提示词。
set -euo pipefail
export GIT_OPTIONAL_LOCKS=0

REPO="${1:?usage: defense-metrics.sh <abs-repo-path> [baseline-ref]}"
BASE="${2:-}"
cd "$REPO"

measure() {
  python3 - "$1" <<'PY'
import os, re, sys
root = sys.argv[1]
os.chdir(root)
SKIP = {'.git', '.workflow', 'target', 'node_modules', 'vendor', 'dist', 'build', '.venv', 'venv', '__pycache__'}
EXT = {'.rs': 'rust', '.py': 'python', '.go': 'go', '.js': 'js', '.jsx': 'js', '.ts': 'js', '.tsx': 'js', '.mjs': 'js', '.cjs': 'js'}

def rust_inline_split(lines):
    mark = [False] * len(lines)
    seams = 0
    i = 0
    while i < len(lines):
        s = lines[i].strip()
        if s.startswith('#[cfg(test)]') or s.startswith('#[cfg(all(test'):
            j = i + 1
            while j < len(lines) and lines[j].strip().startswith('#['):
                j += 1
            if j < len(lines):
                depth, started, k = 0, False, j
                while k < len(lines):
                    depth += lines[k].count('{') - lines[k].count('}')
                    if '{' in lines[k]:
                        started = True
                    if (started and depth <= 0) or (not started and lines[k].rstrip().endswith(';')):
                        break
                    k += 1
                for m in range(i, min(k + 1, len(lines))):
                    mark[m] = True
                if not re.match(r'\s*(pub(\(crate\))?\s+)?mod\s', lines[j]):
                    seams += 1
                i = k + 1
                continue
        i += 1
    return sum(mark), seams

def is_test_file(path, lang):
    parts = path.split(os.sep)
    name = parts[-1]
    if lang == 'rust':
        return parts[0] == 'tests'
    if lang == 'python':
        return 'tests' in parts or 'test' in parts or name.startswith('test_') or name.endswith('_test.py')
    if lang == 'go':
        return name.endswith('_test.go')
    if lang == 'js':
        return '__tests__' in parts or re.search(r'\.(test|spec)\.[cm]?[jt]sx?$', name) is not None
    return False

TEST_NAME = {
    'rust': re.compile(r'#\[(?:tokio::)?test[^\]]*\]\s*(?:#\[[^\]]*\]\s*)*(?:async\s+)?fn\s+([A-Za-z0-9_]+)'),
    'python': re.compile(r'^\s*(?:async\s+)?def\s+(test_[A-Za-z0-9_]*)', re.M),
    'go': re.compile(r'^func\s+(Test[A-Za-z0-9_]*)\s*\(', re.M),
    'js': re.compile(r'\b(?:it|test)\s*\(\s*[\'"`]([^\'"`]+)'),
}
AUDIT = re.compile(r'(^|[_\s-])(p[012][_-]?\d+|rc\d+(?:[_-]\d+)?|rc[_-]\d+|r\d+[_-]\d+|a\d{2}|f\d[_-]\d+|g\d+|v1\d{2,3}|v\d+[._]\d+[._]\d+|round[_\s-]?\d|review[_\s-](?:rc|r)\d|signoff|audit)([_\s-]|$)', re.I)

prod = inline = integ = seams = unsafe = 0
tests = []
langs = set()
for d, dirs, files in os.walk('.'):
    dirs[:] = [x for x in dirs if x not in SKIP]
    for f in files:
        ext = os.path.splitext(f)[1]
        lang = EXT.get(ext)
        if not lang:
            continue
        path = os.path.relpath(os.path.join(d, f))
        try:
            text = open(path, errors='ignore').read()
        except OSError:
            continue
        langs.add(lang)
        lines = text.splitlines()
        tests += TEST_NAME[lang].findall(text)
        if is_test_file(path, lang):
            integ += len(lines)
        elif lang == 'rust':
            unsafe += sum(len(re.findall(r'\bunsafe\b', l)) for l in lines if not l.strip().startswith('//'))
            t, s = rust_inline_split(lines)
            inline += t
            seams += s
            prod += len(lines) - t
        else:
            prod += len(lines)
audit_named = [t for t in tests if AUDIT.search(t)]
print(f"languages={','.join(sorted(langs)) or 'none'}")
print(f"prod_loc={prod}")
print(f"inline_test_loc={inline}")
print(f"integration_test_loc={integ}")
print(f"test_to_prod_ratio={(inline + integ) / max(prod, 1):.2f}")
print(f"test_fn_count={len(tests)}")
print(f"test_avg_loc={(inline + integ) / max(len(tests), 1):.0f}")
print(f"audit_or_version_named_tests={len(audit_named)}")
print(f"cfg_test_seams_in_prod={seams}")
print(f"unsafe_tokens={unsafe}")
PY
}

echo "## defense-metrics: $REPO"
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "HEAD=$(git rev-parse --short HEAD) dirty_files=$(git status --porcelain -uall | wc -l)"
fi
echo "### current worktree"
CUR="$(measure "$REPO")"
echo "$CUR"

if [[ -n "$BASE" ]]; then
  TMP="$(mktemp -d /tmp/defense-metrics.XXXXXX)"
  trap 'rm -rf "$TMP"' EXIT
  git archive "$BASE" | tar -x -C "$TMP"
  echo "### baseline $BASE"
  BL="$(measure "$TMP")"
  echo "$BL"
  echo "### delta (current - baseline)"
  python3 - "$CUR" "$BL" <<'PY'
import sys
def parse(s):
    out = {}
    for l in s.strip().splitlines():
        k, v = l.split('=', 1)
        try:
            out[k] = float(v)
        except ValueError:
            pass
    return out
c, b = parse(sys.argv[1]), parse(sys.argv[2])
for k in c:
    d = c[k] - b.get(k, 0)
    fmt = f"{d:+.2f}" if k.endswith('ratio') else f"{d:+.0f}"
    print(f"{k}: {fmt}")
PY
fi
