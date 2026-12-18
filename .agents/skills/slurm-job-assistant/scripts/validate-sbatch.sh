#!/usr/bin/env bash
#
# validate-sbatch.sh — validacao ESTATICA de um sbatch.slurm
#
# NUNCA executa `sbatch`, `srun`, `scancel` ou qualquer comando que altere o cluster.
# `sbatch --test-only` e validacao remota: so pode ser executado pelo agente apos
# aprovacao explicita (Gate A5), fora deste script.
#
# Uso:
#   validate-sbatch.sh [--workdir DIR] [--partition NOME]... [--json] ARQUIVO
#
# Saida:
#   codigo 0 = APROVADO
#   codigo 2 = APROVADO COM RESSALVAS
#   codigo 3 = REPROVADO
#   codigo 64 = erro de uso
#
# Status: OK | WARN | FAIL | UNVERIFIED

set -Eeuo pipefail

PROG=$(basename "$0")
SBATCH_FILE=""
WORKDIR="$PWD"
JSON=0
KNOWN_PARTITIONS=""

usage() {
    cat <<'EOF'
Uso: validate-sbatch.sh [opcoes] ARQUIVO

Opcoes:
  --workdir DIR        diretorio de submissao (padrao: $PWD)
  --partition NOME     particao conhecida/verificada (repetivel)
  --json               saida JSON
  -h, --help           esta ajuda

Nao executa sbatch. Validacao remota exige autorizacao separada.
EOF
}

die() { printf '%s: %s\n' "$PROG" "$*" >&2; exit 64; }

while [ $# -gt 0 ]; do
    case "$1" in
        --workdir)      [ $# -ge 2 ] || die "--workdir exige valor"; WORKDIR=$2; shift 2 ;;
        --partition)    [ $# -ge 2 ] || die "--partition exige valor"; KNOWN_PARTITIONS="$KNOWN_PARTITIONS $2"; shift 2 ;;
        --json)         JSON=1; shift ;;
        -h|--help)      usage; exit 0 ;;
        --*)            die "opcao desconhecida: $1" ;;
        *)              [ -z "$SBATCH_FILE" ] || die "informe apenas um arquivo"; SBATCH_FILE=$1; shift ;;
    esac
done

[ -n "$SBATCH_FILE" ] || die "informe o arquivo sbatch.slurm"
[ -f "$SBATCH_FILE" ] || die "arquivo nao encontrado: $SBATCH_FILE"
[ -r "$SBATCH_FILE" ] || die "arquivo sem leitura: $SBATCH_FILE"

FINDINGS=()
add() {
    local status=$1 code=$2
    shift 2
    FINDINGS+=("$status|$code|$*")
}

trim() {
    local s=$1
    s=${s#"${s%%[![:space:]]*}"}
    s=${s%"${s##*[![:space:]]}"}
    printf '%s' "$s"
}

# ---------------------------------------------------------------- diretivas
declare -A DIR_COUNT=()
declare -A DIR_VALUE=()

while IFS= read -r line || [ -n "$line" ]; do
    [[ $line =~ ^#SBATCH[[:space:]] ]] || continue
    rest=${line:7}
    rest=$(trim "$rest")
    rawkey=${rest%%[= ]*}
    rest=${rest:${#rawkey}}
    rest=${rest#=}
    rest=$(trim "$rest")
    key=${rawkey#--}
    [ -n "$key" ] || continue
    DIR_COUNT[$key]=$(( ${DIR_COUNT[$key]:-0} + 1 ))
    DIR_VALUE[$key]=$rest
done < "$SBATCH_FILE"

has() { [ -n "${DIR_VALUE[$1]:-}" ]; }
get() { printf '%s' "${DIR_VALUE[$1]:-}"; }

# ---------------------------------------------------------------- sintaxe
if bash -n "$SBATCH_FILE" 2>/dev/null; then
    add OK SYNTAX "bash -n passou"
else
    add FAIL SYNTAX "bash -n falhou (execute: bash -n $SBATCH_FILE)"
fi

if head -n 1 "$SBATCH_FILE" | grep -qE '^#!.*\b(bash|sh)\b'; then
    add OK SHEBANG "shebang presente"
else
    add WARN SHEBANG "sem shebang bash/sh na primeira linha"
fi

if grep -qE '^[[:space:]]*set[[:space:]]+(-[A-Za-z]*e[A-Za-z]*u[A-Za-z]*o[A-Za-z]*|[^#]*pipefail)' "$SBATCH_FILE"; then
    add OK STRICT "modo estrito (set -euo pipefail) presente"
else
    add WARN STRICT "recomendado: set -Eeuo pipefail"
fi

# ---------------------------------------------------------------- obrigatorias
REQUIRED=(job-name partition nodes ntasks cpus-per-task time output error)
for name in "${REQUIRED[@]}"; do
    if has "$name"; then
        add OK "DIR_${name}" "--${name}=$(get "$name")"
    else
        add FAIL "DIR_${name}" "diretiva obrigatoria ausente: --${name}"
    fi
done

if has mem && has mem-per-cpu; then
    add FAIL MEM "use --mem OU --mem-per-cpu, nunca os dois"
elif has mem; then
    add OK MEM "--mem=$(get mem)"
elif has mem-per-cpu; then
    add OK MEM "--mem-per-cpu=$(get mem-per-cpu)"
else
    add FAIL MEM "memoria nao declarada (--mem ou --mem-per-cpu)"
fi

# ---------------------------------------------------------------- duplicatas
for key in "${!DIR_COUNT[@]}"; do
    if [ "${DIR_COUNT[$key]}" -gt 1 ]; then
        add FAIL DUP "diretiva repetida ${DIR_COUNT[$key]}x: --${key}"
    fi
done

# ---------------------------------------------------------------- placeholders
placeholder_lines=$(grep -nE '<[A-Za-z_][^>]*>' "$SBATCH_FILE" || true)
if [ -n "$placeholder_lines" ]; then
    n=$(printf '%s\n' "$placeholder_lines" | wc -l | tr -d ' ')
    add WARN PLACEHOLDER "${n} linha(s) com placeholder; resolva antes de submeter"
    if printf '%s\n' "$placeholder_lines" | grep -qE '^[0-9]+:#SBATCH[[:space:]]'; then
        add FAIL PLACEHOLDER_DIR "diretiva #SBATCH com placeholder nao resolvido"
    fi
else
    add OK PLACEHOLDER "nenhum placeholder pendente"
fi

# ---------------------------------------------------------------- tempo
if has time; then
    t=$(get time)
    if [[ $t =~ ^(infinite|inf)$ ]]; then
        add WARN TIME "walltime '${t}': confirme o limite da particao"
    elif [[ $t =~ ^[0-9]+(-[0-9]+(:[0-9]+){0,2}|(:[0-9]+){1,2})?$ ]]; then
        add OK TIME "formato de tempo aceito: ${t}"
    else
        add FAIL TIME "formato de tempo invalido: ${t}"
    fi
fi

# ---------------------------------------------------------------- memoria
for key in mem mem-per-cpu; do
    if has "$key"; then
        m=$(get "$key")
        if [[ $m =~ ^[0-9]+([KMGTP]B?)?$ ]]; then
            add OK "MEMFMT_${key}" "--${key}=${m}"
        else
            add FAIL "MEMFMT_${key}" "valor de memoria invalido: ${m}"
        fi
    fi
done

# ---------------------------------------------------------------- particao
if has partition; then
    p=$(get partition)
    if [[ $p == *'<'* ]]; then
        add UNVERIFIED PARTITION "particao com placeholder: ${p}"
    elif [ -n "$KNOWN_PARTITIONS" ]; then
        found=0
        for known in $KNOWN_PARTITIONS; do
            [ "$known" = "$p" ] && found=1
        done
        if [ "$found" -eq 1 ]; then
            add OK PARTITION "particao conhecida: ${p}"
        else
            add FAIL PARTITION "particao nao consta na lista verificada: ${p}"
        fi
    else
        add UNVERIFIED PARTITION "particao '${p}' nao conferida (use --partition)"
    fi
fi

# ---------------------------------------------------------------- gpu
if has gres; then
    add UNVERIFIED GRES "--gres=$(get gres); confirme o formato no cluster"
fi

# ---------------------------------------------------------------- diretorios de saida
for key in output error; do
    if has "$key"; then
        f=$(get "$key")
        d=$(dirname "$f")
        if [[ $f == *'%'* ]]; then
            d=$(dirname "$f")
        fi
        if [[ $d == /* ]]; then
            target=$d
        else
            target="$WORKDIR/$d"
        fi
        if [ -d "$target" ]; then
            add OK "OUTDIR_${key}" "diretorio existe: ${target}"
        elif grep -qE "mkdir[[:space:]]+-p[[:space:]]+[\"']?${d//./\\.}" "$SBATCH_FILE"; then
            add OK "OUTDIR_${key}" "diretorio ${d} criado no job"
        else
            add FAIL "OUTDIR_${key}" "diretorio inexistente e sem mkdir -p: ${target}"
        fi
    fi
done

# ---------------------------------------------------------------- executavel
exec_line=$(grep -E '^[[:space:]]*EXECUTABLE=' "$SBATCH_FILE" | tail -n 1 || true)
if [ -n "$exec_line" ]; then
    exe=${exec_line#*=}
    exe=${exe%\"}; exe=${exe#\"}
    exe=${exe%\'}; exe=${exe#\'}
    if [[ $exe == *'<'* ]]; then
        add UNVERIFIED EXECUTABLE "EXECUTABLE ainda e placeholder: ${exe}"
    elif [[ $exe == /* ]]; then
        if [ -x "$exe" ]; then
            add OK EXECUTABLE "executavel existe: ${exe}"
        else
            add FAIL EXECUTABLE "executavel inexistente/sem +x: ${exe}"
        fi
    else
        if [ -x "$WORKDIR/$exe" ]; then
            add OK EXECUTABLE "executavel existe: $WORKDIR/$exe"
        else
            add UNVERIFIED EXECUTABLE "caminho relativo nao verificado: ${exe}"
        fi
    fi
fi

# ---------------------------------------------------------------- anti-padroes
body=$(grep -vE '^[[:space:]]*#' "$SBATCH_FILE" || true)
if printf '%s\n' "$body" | grep -vE 'sbatch[[:space:]]+(--version|-V|--help)' | grep -qE '(^|[^[:alnum:]_])sbatch([[:space:]]|$)'; then
    add FAIL NO_SUBMIT "o job contem chamada a 'sbatch'; submissao e proibida aqui"
fi
if printf '%s\n' "$body" | grep -qE '(^|[^[:alnum:]_])scancel([[:space:]]|$)'; then
    add FAIL NO_CANCEL "o job contem chamada a 'scancel'"
fi
if grep -q 'srun' "$SBATCH_FILE" && grep -qE '(^|[^[:alnum:]_])mpirun([[:space:]]|$)' "$SBATCH_FILE"; then
    add WARN LAUNCHER "srun e mpirun no mesmo job: risco de processos duplicados"
fi
if grep -q -- '-march=native' "$SBATCH_FILE"; then
    add WARN MARCH "-march=native: binario pode nao rodar em outro modelo de CPU"
fi
if ! grep -q 'SLURM_SUBMIT_DIR' "$SBATCH_FILE"; then
    add WARN WORKDIR "recomendado derivar caminho de SLURM_SUBMIT_DIR"
fi

# ---------------------------------------------------------------- resultado
fails=0; warns=0; unver=0
for item in "${FINDINGS[@]}"; do
    status=${item%%|*}
    case "$status" in
        FAIL) fails=$((fails+1)) ;;
        WARN) warns=$((warns+1)) ;;
        UNVERIFIED) unver=$((unver+1)) ;;
    esac
done

if [ "$fails" -gt 0 ]; then
    RESULT="REPROVADO"; EXITCODE=3
elif [ "$warns" -gt 0 ] || [ "$unver" -gt 0 ]; then
    RESULT="APROVADO COM RESSALVAS"; EXITCODE=2
else
    RESULT="APROVADO"; EXITCODE=0
fi

if [ "$JSON" -eq 1 ]; then
    json_escape() {
        local s=$1
        s=${s//\\/\\\\}
        s=${s//\"/\\\"}
        s=${s//$'\n'/\\n}
        printf '%s' "$s"
    }
    printf '{"file":"%s","result":"%s","exit_code":%d,"failures":%d,"warnings":%d,"unverified":%d,"findings":[' \
        "$(json_escape "$SBATCH_FILE")" "$RESULT" "$EXITCODE" "$fails" "$warns" "$unver"
    first=1
    for item in "${FINDINGS[@]}"; do
        IFS='|' read -r status code msg <<< "$item"
        [ "$first" -eq 1 ] || printf ','
        first=0
        printf '{"status":"%s","code":"%s","message":"%s"}' \
            "$(json_escape "$status")" "$(json_escape "$code")" "$(json_escape "$msg")"
    done
    printf ']}\n'
else
    printf '== validate-sbatch: %s ==\n' "$SBATCH_FILE"
    for item in "${FINDINGS[@]}"; do
        IFS='|' read -r status code msg <<< "$item"
        printf '[%-10s] %-18s %s\n' "$status" "$code" "$msg"
    done
    printf '\nResultado: %s (%d falha(s), %d ressalva(s), %d nao verificado(s))\n' \
        "$RESULT" "$fails" "$warns" "$unver"
    printf 'Validacao estatica apenas. Nenhum job foi submetido.\n'
fi

exit "$EXITCODE"
