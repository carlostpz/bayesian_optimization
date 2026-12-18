#!/bin/bash

# =====================================================
# RASCUNHO DE JOB SLURM
# Projeto: <slug>
# Status: RASCUNHO
# Skill: slurm-job-assistant
# Hipoteses: <o que ainda nao foi confirmado>
# Aprovacoes: A0 <data> | A1 <data> | A2 <data>
# =====================================================
# Regras:
#   - Campos <PREENCHER> devem ser resolvidos antes da validacao.
#   - Toda diretiva precisa de justificativa nos requisitos/perfil.
#   - Nao remover set -Eeuo pipefail para "fazer passar".
# =====================================================

#SBATCH --job-name=<nome-curto>
#SBATCH --partition=<particao-verificada>
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=<n>
#SBATCH --mem=<X>G
#SBATCH --time=<HH:MM:SS>
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

# Descomente apenas o que o perfil confirmar:
##SBATCH --gres=gpu:<n>
##SBATCH --array=<faixa>[%<concorrencia>]
##SBATCH --signal=B:TERM@120
##SBATCH --open-mode=append
##SBATCH --requeue
##SBATCH --dependency=afterok:<JOBID>

set -Eeuo pipefail
umask 027

PROJECT_DIR="${SLURM_SUBMIT_DIR:-$PWD}"
cd "$PROJECT_DIR"

mkdir -p logs results

JOB_ID="${SLURM_JOB_ID:-local-$$}"
META="logs/metadata-${JOB_ID}.txt"

log() { printf '[%s] %s\n' "$(date -Is)" "$*"; }

finish() {
    local rc=$?
    log "fim do job rc=${rc}"
    exit "$rc"
}
trap finish EXIT

log "job_id=${JOB_ID}"
log "job_name=${SLURM_JOB_NAME:-N/A}"
log "node=$(hostname -f)"
log "project_dir=${PROJECT_DIR}"
log "start=$(date -Is)"

# =====================================================
# 1. Metadados (gravar ANTES do calculo)
# =====================================================
{
    echo "job_id=${JOB_ID}"
    echo "job_name=${SLURM_JOB_NAME:-N/A}"
    echo "partition=${SLURM_JOB_PARTITION:-N/A}"
    echo "node=$(hostname -f)"
    echo "nodes=${SLURM_JOB_NUM_NODES:-N/A}"
    echo "ntasks=${SLURM_NTASKS:-N/A}"
    echo "cpus_per_task=${SLURM_CPUS_PER_TASK:-N/A}"
    echo "gres=${SLURM_JOB_GRES:-N/A}"
    echo "cuda_visible_devices=${CUDA_VISIBLE_DEVICES:-N/A}"
    echo "omp_num_threads=${OMP_NUM_THREADS:-N/A}"
    echo "start=$(date -Is)"
    echo "git_commit=$(git rev-parse HEAD 2>/dev/null || echo 'N/A')"
    echo "git_status=$(git status --porcelain 2>/dev/null | tr '\n' ';' || true)"
    echo "slurm_version=$(sbatch --version 2>/dev/null || echo 'N/A')"
    echo "--- lscpu ---"
    lscpu 2>/dev/null || true
    echo "--- modules ---"
    module list 2>&1 || true
    echo "--- gpu ---"
    nvidia-smi -q 2>/dev/null | head -40 || true
} > "$META" 2>&1 || log "aviso: metadados incompletos em $META"

# =====================================================
# 2. Ambiente
# =====================================================
# TODO: module purge
# TODO: module load <stack-verificada>
# TODO: source <caminho-verificado>/activate

# Exemplo (descomente e ajuste):
# export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
# export OMP_PROC_BIND=close
# export OMP_PLACES=cores

# =====================================================
# 3. Verificacoes (falhar cedo e explicitamente)
# =====================================================
EXECUTABLE="<PREENCHER>"

[ -x "$EXECUTABLE" ] || { log "erro: executavel ausente ou sem permissao: $EXECUTABLE"; exit 2; }

# TODO: validar arquivo de entrada
# INPUT="<PREENCHER>"
# [ -r "$INPUT" ] || { log "erro: entrada ilegivel: $INPUT"; exit 2; }

# TODO: se houver GPU, validar visibilidade
# test -n "${CUDA_VISIBLE_DEVICES:-}" || { log "erro: GPU nao alocada"; exit 3; }

# =====================================================
# 4. Execucao
# =====================================================
# Substitua o bloco abaixo. Exemplos:
#   serial:  srun --ntasks=1 --cpus-per-task="${SLURM_CPUS_PER_TASK:-1}" "$EXECUTABLE" --arg "<valor>"
#   openmp:  srun --ntasks=1 --cpus-per-task="${SLURM_CPUS_PER_TASK:-1}" --cpu-bind=cores "$EXECUTABLE"
#   mpi:     srun --ntasks="${SLURM_NTASKS:-1}" --cpu-bind=cores "$EXECUTABLE"

log "TODO: substituir este bloco pela execucao real"

# "$EXECUTABLE" --param "<PREENCHER>" | tee "results/saida-${JOB_ID}.txt"

# =====================================================
# 5. Encerramento
# =====================================================
log "end=$(date -Is)"
