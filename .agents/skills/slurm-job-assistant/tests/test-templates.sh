#!/usr/bin/env bash
#
# test-templates.sh — valida estrutura dos templates e o fluxo dos scripts.
# Usa apenas diretorio temporario; nao escreve no repositorio.

set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

PASS=0
FAIL=0
SKIP=0
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

ok()   { PASS=$((PASS+1)); printf '[PASS] %s\n' "$*"; }
bad()  { FAIL=$((FAIL+1)); printf '[FAIL] %s\n' "$*"; }
skip() { SKIP=$((SKIP+1)); printf '[SKIP] %s\n' "$*"; }

has_text() {
    local file=$1 pattern=$2
    if grep -qE "$pattern" "$file"; then ok "conteudo: $file -> $pattern"; else bad "conteudo ausente: $file -> $pattern"; fi
}

# ---------------------------------------------------------------- arquivos
for file in \
    templates/sbatch.slurm \
    templates/README.md \
    templates/STATUS.md \
    templates/DECISIONS.md \
    templates/HANDOFF.md \
    templates/execution-manifest.md \
    templates/.gitignore \
    templates/cluster-profile/cluster.yaml \
    templates/cluster-profile/partitions.yaml \
    templates/cluster-profile/software.yaml \
    templates/cluster-profile/storage.yaml; do
    if [ -f "$file" ]; then ok "arquivo: $file"; else bad "arquivo ausente: $file"; fi
done

# ---------------------------------------------------------------- conteudo minimo
has_text templates/sbatch.slurm 'set -Eeuo pipefail'
has_text templates/sbatch.slurm 'mkdir -p logs'
has_text templates/sbatch.slurm '^#SBATCH --job-name='
has_text templates/sbatch.slurm '^#SBATCH --time='
has_text templates/sbatch.slurm '^#SBATCH --output='
has_text templates/README.md '## 8\. Submiss'
has_text templates/STATUS.md 'Etapa atual'
has_text templates/STATUS.md 'Pr[oó]xima a[cç][aã]o'
has_text templates/DECISIONS.md 'Contexto:'
has_text templates/DECISIONS.md 'Justificativa:'
has_text templates/DECISIONS.md 'Status:'
has_text templates/HANDOFF.md 'Instru[cç][oõ]es para o pr[oó]ximo agente'
has_text templates/execution-manifest.md 'Previsto'
has_text templates/execution-manifest.md 'Medido'
has_text templates/.gitignore 'results/'

instructions=$(grep -cE '^[0-9]{1,2}\. ' templates/HANDOFF.md || true)
if [ "$instructions" -ge 12 ]; then ok "HANDOFF contem >= 12 instrucoes ($instructions)"; else bad "HANDOFF instrucoes insuficientes ($instructions)"; fi

# ---------------------------------------------------------------- YAML
if command -v ruby >/dev/null 2>&1; then
    for file in templates/cluster-profile/*.yaml; do
        if ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$file" 2>/dev/null; then
            ok "YAML valido: $file"
        else
            bad "YAML invalido: $file"
        fi
    done
else
    skip "ruby ausente: validacao YAML nao executada"
fi

# ---------------------------------------------------------------- template em rascunho deve reprovar
set +e
./scripts/validate-sbatch.sh templates/sbatch.slurm >/dev/null 2>&1
rc=$?
set -e
if [ "$rc" -eq 3 ]; then ok "template em rascunho REPROVADO (rc=3)"; else bad "template em rascunho rc=$rc (esperado 3)"; fi

# ---------------------------------------------------------------- job completo deve aprovar
mkdir -p "$TMP/job/logs"
cat > "$TMP/job/run.sh" <<'EOF'
#!/bin/bash
echo ok
EOF
chmod +x "$TMP/job/run.sh"
cat > "$TMP/job/sbatch.slurm" <<'EOF'
#!/bin/bash
#SBATCH --job-name=teste
#SBATCH --partition=cpu
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=2
#SBATCH --mem=1G
#SBATCH --time=00:05:00
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err
set -Eeuo pipefail
cd "$SLURM_SUBMIT_DIR"
mkdir -p logs
EXECUTABLE="./run.sh"
[ -x "$EXECUTABLE" ] || exit 2
srun --ntasks=1 "$EXECUTABLE"
EOF

set +e
./scripts/validate-sbatch.sh --workdir "$TMP/job" --partition cpu "$TMP/job/sbatch.slurm" >/dev/null 2>&1
rc=$?
set -e
if [ "$rc" -eq 0 ]; then ok "job completo APROVADO (rc=0)"; else bad "job completo rc=$rc (esperado 0)"; fi

set +e
./scripts/validate-sbatch.sh --json --workdir "$TMP/job" --partition cpu "$TMP/job/sbatch.slurm" > "$TMP/validate.json" 2>/dev/null
rc=$?
set -e
if [ "$rc" -eq 0 ] && python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$TMP/validate.json" 2>/dev/null; then
    ok "saida JSON do validador e valida"
else
    bad "saida JSON do validador invalida"
fi

# ---------------------------------------------------------------- manifesto
cat > "$TMP/job/logs/metadata-123.txt" <<'EOF'
job_id=123
job_name=teste
node=node01
partition=cpu
start=2026-12-11T10:00:00
end=2026-12-11T10:01:00
EOF
cat > "$TMP/sacct.txt" <<'EOF'
JobID|JobName|State|ExitCode|Elapsed|Timelimit|ReqMem|MaxRSS|AllocCPUS|NodeList
123|teste|COMPLETED|0:0|00:01:00|00:05:00|1G|512M|2|node01
EOF
cat > "$TMP/scontrol.txt" <<'EOF'
JobId=123 JobName=teste JobState=COMPLETED UserId=william(1000) Partition=cpu NumNodes=1 NodeList=node01 ExitCode=0:0 RunTime=00:01:00
EOF

set +e
python3 scripts/generate-manifest.py --job-id 123 --job-dir "$TMP/job" \
    --sacct-file "$TMP/sacct.txt" --scontrol-file "$TMP/scontrol.txt" \
    --offline --out "$TMP/manifest.md" >/dev/null 2>&1
rc=$?
set -e
if [ "$rc" -eq 0 ] && grep -q 'COMPLETED' "$TMP/manifest.md" && grep -q '512M' "$TMP/manifest.md"; then
    ok "manifesto gerado com estado e memoria medidos"
else
    bad "falha ao gerar manifesto (rc=$rc)"
fi

set +e
python3 scripts/generate-manifest.py --job-id 123 --job-dir "$TMP/job" \
    --sacct-file "$TMP/sacct.txt" --offline --out "$TMP/manifest.md" >/dev/null 2>&1
rc=$?
set -e
if [ "$rc" -eq 2 ]; then ok "manifesto nao sobrescreve sem --force"; else bad "protecao de sobrescrita rc=$rc (esperado 2)"; fi

# ---------------------------------------------------------------- cenarios
SCENARIOS=(
    cpu-single cpu-openmp gpu-cuda mpi python job-array
    incomplete-requirements unknown-cluster handoff-continuity
    preexisting-workspace safety-no-submit
)
for name in "${SCENARIOS[@]}"; do
    file="tests/scenarios/${name}.md"
    if [ -f "$file" ]; then
        ok "cenario presente: $name"
        if grep -q 'Critérios de aceitação' "$file" && grep -q 'Anti-padrões' "$file"; then
            ok "cenario estruturado: $name"
        else
            bad "cenario sem criterios/anti-padroes: $name"
        fi
    else
        bad "cenario ausente: $file"
    fi
done

# ---------------------------------------------------------------- resumo
printf '\n== test-templates: %d passed, %d failed, %d skipped ==\n' "$PASS" "$FAIL" "$SKIP"
[ "$FAIL" -eq 0 ]
