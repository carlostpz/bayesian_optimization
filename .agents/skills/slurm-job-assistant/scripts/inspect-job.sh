#!/usr/bin/env bash
#
# inspect-job.sh — inspecao SOMENTE LEITURA de um job Slurm
#
# Proibido neste script: sbatch, srun, scancel, scontrol update, sacctmgr.
# Nao altera estado; apenas consulta scontrol/squeue/sacct/seff.
#
# Uso:
#   inspect-job.sh [--json] [--offline] JOBID
#
#   --offline   nao consulta o scheduler; apenas valida argumentos
#
# Codigos: 0 = dados obtidos; 2 = job/contabilidade indisponivel; 64 = uso invalido

set -Eeuo pipefail

PROG=$(basename "$0")
JOB_ID=""
JSON=0
OFFLINE=0

usage() {
    cat <<'EOF'
Uso: inspect-job.sh [--json] [--offline] JOBID

JOBID aceita apenas digitos e '_' (ex.: 12345, 12345_7).
Somente leitura: nao submete, nao cancela, nao altera nada.
EOF
}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 64; }

while [ $# -gt 0 ]; do
    case "$1" in
        --json)    JSON=1; shift ;;
        --offline) OFFLINE=1; shift ;;
        -h|--help) usage; exit 0 ;;
        --*)       die "opcao desconhecida: $1" ;;
        *)         [ -z "$JOB_ID" ] || die "informe apenas um JOBID"; JOB_ID=$1; shift ;;
    esac
done

[ -n "$JOB_ID" ] || die "informe o JOBID"
case "$JOB_ID" in
    *[!0-9_]*) die "JOBID invalido: use apenas digitos e '_'" ;;
    _*|*_|*__*) die "JOBID invalido: formato de array esperado e <id>_<task>" ;;
esac

have() { command -v "$1" >/dev/null 2>&1; }
run_ro() { "$@" 2>&1 || true; }

if [ "$OFFLINE" -eq 1 ]; then
    if [ "$JSON" -eq 1 ]; then
        printf '{"job_id":"%s","offline":true,"available":false}\n' "$JOB_ID"
    else
        printf 'JOBID %s: modo offline, nenhuma consulta realizada.\n' "$JOB_ID"
    fi
    exit 0
fi

SINFO=""; SQUEUE=""; SCONTROL=""; SACCT=""; SEFF=""
if have sinfo; then SINFO=1; fi
if have squeue; then SQUEUE=1; fi
if have scontrol; then SCONTROL=1; fi
if have sacct; then SACCT=1; fi
if have seff; then SEFF=1; fi

if [ -z "$SQUEUE$SCONTROL$SACCT" ]; then
    printf '%s: cliente Slurm nao encontrado neste host\n' "$PROG" >&2
    exit 2
fi

queued=""
job_show=""
if [ -n "$SQUEUE" ]; then
    queued=$(squeue -h -j "$JOB_ID" -o '%i|%P|%j|%u|%T|%M|%l|%D|%R' 2>/dev/null || true)
fi
if [ -n "$SCONTROL" ]; then
    job_show=$(scontrol show job "$JOB_ID" 2>/dev/null || true)
fi

if [ -z "$queued" ] && ! printf '%s' "$job_show" | grep -q 'JobId='; then
    if [ -n "$SACCT" ]; then
        acct_probe=$(sacct -n -P -j "$JOB_ID" --format=JobID 2>/dev/null || true)
        [ -n "$acct_probe" ] || { printf '%s: job %s nao encontrado (nem na fila, nem no accounting)\n' "$PROG" "$JOB_ID" >&2; exit 2; }
    else
        printf '%s: job %s nao encontrado\n' "$PROG" "$JOB_ID" >&2
        exit 2
    fi
fi

acct=""
if [ -n "$SACCT" ]; then
    acct=$(sacct -P -j "$JOB_ID" \
        --format=JobID,JobName,State,ExitCode,Elapsed,Timelimit,ReqMem,MaxRSS,AllocCPUS,NodeList 2>/dev/null || true)
fi

# ---------------------------------------------------------------- resumo
summary_state=""; summary_exit=""; summary_elapsed=""; summary_rss=""; summary_nodes=""
if [ -n "$acct" ]; then
    summary_line=$(printf '%s\n' "$acct" | awk -F'|' -v id="$JOB_ID" '
        NR == 1 { next }
        $1 == id { print $3 "|" $4 "|" $5 "|" $8 "|" $10; found=1; exit }
        $1 ~ ("^" id "\\.") && !found { print $3 "|" $4 "|" $5 "|" $8 "|" $10; found=1 }
    ') || true
    if [ -n "${summary_line:-}" ]; then
        IFS='|' read -r summary_state summary_exit summary_elapsed summary_rss summary_nodes <<< "$summary_line" || true
    fi
fi
if [ -z "$summary_state" ] && [ -n "$queued" ]; then
    IFS='|' read -r _ _ _ _ summary_state summary_elapsed _ _ summary_nodes <<< "$queued" || true
fi
if [ -z "$summary_state" ] && [ -n "$job_show" ]; then
    summary_state=$(printf '%s\n' "$job_show" | grep -oE 'JobState=[^ ]+' | head -n 1 | cut -d= -f2)
fi

[ -n "$summary_state" ] || summary_state="DESCONHECIDO"
[ -n "$summary_exit" ]  || summary_exit="N/A"
[ -n "$summary_elapsed" ] || summary_elapsed="N/A"
[ -n "$summary_rss" ]   || summary_rss="N/A"
[ -n "$summary_nodes" ] || summary_nodes="N/A"

if [ "$JSON" -eq 1 ]; then
    esc() { local s=$1; s=${s//\\/\\\\}; s=${s//\"/\\\"}; s=${s//$'\n'/\\n}; printf '%s' "$s"; }
    printf '{"job_id":"%s","state":"%s","exit_code":"%s","elapsed":"%s","max_rss":"%s","nodes":"%s","in_queue":%s,"has_accounting":%s,"seff":%s}\n' \
        "$(esc "$JOB_ID")" "$(esc "$summary_state")" "$(esc "$summary_exit")" "$(esc "$summary_elapsed")" \
        "$(esc "$summary_rss")" "$(esc "$summary_nodes")" \
        "$([ -n "$queued" ] && echo true || echo false)" \
        "$([ -n "$acct" ] && echo true || echo false)" \
        "$([ -n "$SEFF" ] && echo true || echo false)"
    exit 0
fi

printf '== inspect-job: %s ==\n' "$JOB_ID"
printf 'Estado: %s | ExitCode: %s | Elapsed: %s | MaxRSS: %s | Nos: %s\n' \
    "$summary_state" "$summary_exit" "$summary_elapsed" "$summary_rss" "$summary_nodes"

if [ -n "$queued" ]; then
    printf '\n-- squeue --\n%s\n' "$queued"
else
    printf '\n-- squeue --\nnao esta na fila (pode ter terminado)\n'
fi

if [ -n "$job_show" ]; then
    printf '\n-- scontrol show job (campos principais) --\n'
    printf '%s\n' "$job_show" | grep -E 'JobId=|JobName=|UserId=|Partition=|JobState=|Reason=|RunTime=|TimeLimit=|NodeList=|ExitCode=|NumNodes=|NumCPUs=|TRES=|GRES=' || true
else
    printf '\n-- scontrol show job --\nindisponivel (job pode ter saido da memoria do scheduler)\n'
fi

if [ -n "$acct" ]; then
    printf '\n-- sacct --\n'
    printf '%s\n' "$acct" | head -n 21
    if [ "$(printf '%s\n' "$acct" | wc -l)" -gt 21 ]; then
        printf '(... saida truncada em 20 linhas; use sacct diretamente para o restante)\n'
    fi
else
    printf '\n-- sacct --\naccounting indisponivel\n'
fi

if [ -n "$SEFF" ]; then
    printf '\n-- seff --\n'
    seff "$JOB_ID" 2>&1 || true
fi

printf '\nSomente leitura: nenhum job foi submetido, cancelado ou alterado.\n'
exit 0
