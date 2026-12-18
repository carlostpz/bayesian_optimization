#!/usr/bin/env bash
#
# test-syntax.sh — valida sintaxe, frontmatter, links e limites da skill.
# Nao consulta o cluster e nao escreve no repositorio.

set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

PASS=0
FAIL=0
SKIP=0

ok()   { PASS=$((PASS+1)); printf '[PASS] %s\n' "$*"; }
bad()  { FAIL=$((FAIL+1)); printf '[FAIL] %s\n' "$*"; }
skip() { SKIP=$((SKIP+1)); printf '[SKIP] %s\n' "$*"; }

# ---------------------------------------------------------------- bash/python
while IFS= read -r file; do
    if bash -n "$file" 2>/dev/null; then
        ok "bash -n ${file#"$ROOT"/}"
    else
        bad "bash -n ${file#"$ROOT"/}"
    fi
done < <(find scripts tests -type f -name '*.sh' | sort; printf '%s\n' templates/sbatch.slurm)

while IFS= read -r file; do
    if python3 -c 'import sys; compile(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1], "exec")' "$file" 2>/dev/null; then
        ok "python compile ${file#"$ROOT"/}"
    else
        bad "python compile ${file#"$ROOT"/}"
    fi
done < <(find scripts -type f -name '*.py' | sort)

# ---------------------------------------------------------------- executaveis
for file in scripts/validate-sbatch.sh scripts/inspect-job.sh scripts/generate-manifest.py; do
    if [ -x "$file" ]; then ok "executavel: $file"; else bad "sem bit +x: $file"; fi
done

# ---------------------------------------------------------------- frontmatter e links
frontmatter_out=$(python3 - "$ROOT" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
skill = root / "SKILL.md"
text = skill.read_text(encoding="utf-8")
match = re.match(r"^---\n(.*?)\n---\n", text, re.S)
if not match:
    print("FAIL frontmatter ausente")
    raise SystemExit(0)

block = match.group(1)
name_match = re.search(r"^name:\s*(\S+)", block, re.M)
desc_match = re.search(r"^description:\s*'(.*)'\s*$", block, re.M | re.S)

print(f"{'PASS' if name_match and name_match.group(1) == skill.parent.name else 'FAIL'} name corresponde a pasta")
print(f"{'PASS' if desc_match and len(desc_match.group(1)) <= 1024 else 'FAIL'} description <= 1024 chars")
print(f"{'PASS' if len(text.splitlines()) <= 500 else 'FAIL'} SKILL.md <= 500 linhas ({len(text.splitlines())})")

links = set(re.findall(r"\]\(\./([^)#]+)\)", text))
missing = sorted(link for link in links if not (skill.parent / link).exists())
print(f"{'PASS' if not missing else 'FAIL'} links relativos resolvem ({len(links)})")
if missing:
    print("  ausentes:", ", ".join(missing))
PY
)
printf '%s\n' "$frontmatter_out"
PASS=$((PASS + $(printf '%s\n' "$frontmatter_out" | grep -c '^PASS' || true)))
FAIL=$((FAIL + $(printf '%s\n' "$frontmatter_out" | grep -c '^FAIL' || true)))

# ---------------------------------------------------------------- caminhos absolutos
absolute=$(grep -rInE "(^|[[:space:]\"'=:])/(home|scratch|opt)/" \
    SKILL.md references templates scripts profiles 2>/dev/null || true)
if [ -z "$absolute" ]; then
    ok "nenhum caminho absoluto de maquina"
else
    bad "caminho absoluto encontrado"
    printf '%s\n' "$absolute"
fi

# ---------------------------------------------------------------- sem submissao
invocations=""
for file in scripts/*.sh; do
    found=$(grep -nE '(^|[;&|])[[:space:]]*(sbatch|scancel)[[:space:]]' "$file" \
        | grep -vE ':[0-9]+:[[:space:]]*#' || true)
    [ -z "$found" ] || invocations="$invocations"$'\n'"$found"
done
py_invocations=$(grep -nE "subprocess.*[\"'](sbatch|scancel)" scripts/*.py 2>/dev/null || true)
if [ -z "$invocations$py_invocations" ]; then
    ok "scripts nao invocam sbatch/scancel"
else
    bad "invocacao de sbatch/scancel em script"
    printf '%s\n%s\n' "$invocations" "$py_invocations"
fi

# ---------------------------------------------------------------- smoke de CLI
if ./scripts/validate-sbatch.sh --help >/dev/null 2>&1; then ok "validate-sbatch --help"; else bad "validate-sbatch --help"; fi
if ./scripts/inspect-job.sh --help >/dev/null 2>&1; then ok "inspect-job --help"; else bad "inspect-job --help"; fi
if python3 scripts/generate-manifest.py --help >/dev/null 2>&1; then ok "generate-manifest --help"; else bad "generate-manifest --help"; fi

if ./scripts/inspect-job.sh --offline 1 >/dev/null 2>&1; then
    ok "inspect-job --offline"
else
    bad "inspect-job --offline"
fi

if ./scripts/inspect-job.sh '1;id' >/dev/null 2>&1; then
    bad "inspect-job aceitou JOBID invalido"
else
    rc=$?
    if [ "$rc" -eq 64 ]; then ok "inspect-job rejeita JOBID invalido"; else bad "inspect-job rc=$rc para JOBID invalido"; fi
fi

# ---------------------------------------------------------------- resumo
printf '\n== test-syntax: %d passed, %d failed, %d skipped ==\n' "$PASS" "$FAIL" "$SKIP"
[ "$FAIL" -eq 0 ]
