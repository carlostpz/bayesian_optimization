#!/usr/bin/env bash
# generate-report.sh — consolida evidências de reports/ em um relatório Markdown.
# Somente leitura sobre os arquivos de entrada; escreve apenas o relatório de saída.
# Uso: bash generate-report.sh [--reports DIR] [--out ARQUIVO] [--title TITULO]
set -uo pipefail

REPORTS_DIR="./reports"
OUT=""
TITLE="Resultados consolidados"

usage() {
  cat <<'EOF'
Uso: generate-report.sh [--reports DIR] [--out ARQUIVO] [--title TITULO]

Lê reports/metadata-<modo>-<jobid>.txt e o CSV correspondente
(reports/<modo>-<jobid>.csv), no formato chave=valor, e produz uma tabela
Markdown com metadados, métricas e alertas de integridade.

Sem --out, imprime em stdout.
Códigos: 0 = ok, 2 = uso inválido, 3 = diretório sem evidências.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -r|--reports) REPORTS_DIR="${2:-}"; [[ -n "$REPORTS_DIR" ]] || { echo "erro: --reports exige diretório" >&2; exit 2; }; shift 2 ;;
    -o|--out) OUT="${2:-}"; [[ -n "$OUT" ]] || { echo "erro: --out exige arquivo" >&2; exit 2; }; shift 2 ;;
    -t|--title) TITLE="${2:-}"; [[ -n "$TITLE" ]] || { echo "erro: --title exige texto" >&2; exit 2; }; shift 2 ;;
    *) echo "erro: argumento desconhecido: $1" >&2; usage >&2; exit 2 ;;
  esac
done

[[ -d "$REPORTS_DIR" ]] || { echo "erro: diretório não encontrado: $REPORTS_DIR" >&2; exit 3; }

shopt -s nullglob
metadata_files=("$REPORTS_DIR"/metadata-*.txt)
shopt -u nullglob

if [[ ${#metadata_files[@]} -eq 0 ]]; then
  echo "erro: nenhum metadata-*.txt em $REPORTS_DIR" >&2
  exit 3
fi

# get_meta <arquivo> <chave>
get_meta() {
  awk -F= -v k="$2" '$1==k { sub("^[^=]*=", ""); print; exit }' "$1"
}

# get_csv <arquivo_csv> <chave>: primeiro valor encontrado no CSV chave=valor
get_csv() {
  [[ -f "$1" ]] || return 0
  tr ',\n' '\n\n' < "$1" | awk -F= -v k="$2" '$1==k { sub("^[^=]*=", ""); print; exit }'
}

# render_csv <arquivo>: converte "k=v,k=v" (1..n linhas) em bullets
render_csv() {
  tr ',\n' '\n\n' < "$1" | awk -F= 'NF>=2 && $1!="" {
      key=$1; sub("^[^=]*=", "", key);
      value=$0; sub("^[^=]*=", "", value);
      printf "- **%s**: %s\n", key, value
  }'
}

emit() {
  echo "# $TITLE"
  echo
  echo "Gerado em $(date -Is) a partir de \`$REPORTS_DIR\`."
  echo "Nenhum valor foi recalculado: os números vêm dos arquivos originais."
  echo

  echo "## Visão geral"
  echo
  echo "| Job | Modo | Nó | Partição | GPUs visíveis | N | Reps | nvcc/toolkit |"
  echo "|---|---|---|---|---|---|---|---|"
  local mf
  for mf in "${metadata_files[@]}"; do
    local base job mode node part gpus n reps nvcc csv
    base="$(basename "$mf" .txt)"
    base="${base#metadata-}"
    job="$(get_meta "$mf" job_id)"
    node="$(get_meta "$mf" node)"
    part="$(get_meta "$mf" partition)"
    gpus="$(get_meta "$mf" cuda_visible_devices)"
    mode="${base%-"$job"}"
    csv="$REPORTS_DIR/${mode}-${job}.csv"
    n="$(get_meta "$mf" n)";      [[ -n "$n" ]] || n="$(get_csv "$csv" n)"
    reps="$(get_meta "$mf" reps)"; [[ -n "$reps" ]] || reps="$(get_csv "$csv" reps)"
    nvcc="$(get_meta "$mf" cuda_prefix)"
    if [[ -n "$nvcc" ]]; then
      local rel
      rel="$(grep -m1 -o 'release [0-9.]*' "$mf" || true)"
      nvcc="${rel:-$(basename "$nvcc")}"
    fi
    echo "| ${job:-?} | ${mode:-?} | ${node:--} | ${part:--} | ${gpus:--} | ${n:--} | ${reps:--} | ${nvcc:--} |"
  done
  echo

  local mf
  for mf in "${metadata_files[@]}"; do
    local base job mode csv
    base="$(basename "$mf" .txt)"
    base="${base#metadata-}"
    job="$(get_meta "$mf" job_id)"
    mode="${base%-"$job"}"
    csv="$REPORTS_DIR/${mode}-${job}.csv"

    echo "## ${mode:-job} — job ${job:-?}"
    echo
    echo "**Metadados**"
    echo
    echo '```text'
    cat "$mf"
    echo '```'
    echo

    if [[ -f "$csv" ]]; then
      echo "**Métricas (\`$(basename "$csv")\`)**"
      echo
      render_csv "$csv"
      echo
    else
      echo "**Métricas**: CSV correspondente não encontrado (\`$(basename "$csv")\`)."
      echo
    fi

    echo "**Alertas de integridade**"
    echo
    local alerts=0
    if [[ -z "$(get_meta "$mf" node)" ]]; then
      echo "- nó ausente no metadado"; alerts=$((alerts + 1))
    fi
    if [[ -z "$(get_meta "$mf" date)" ]]; then
      echo "- data ausente no metadado"; alerts=$((alerts + 1))
    fi
    local gres cvd
    gres="$(get_meta "$mf" gres)"
    cvd="$(get_meta "$mf" cuda_visible_devices)"
    if [[ "$gres" == "none" && ( "$mode" == *gpu* ) ]]; then
      echo "- job de GPU com \`gres=none\`: registrar GRES via \`scontrol show job\` em vez de \`SLURM_JOB_GRES\`"
      alerts=$((alerts + 1))
    fi
    if [[ -z "$(get_meta "$mf" n)" ]]; then
      echo "- \`N\` não está no metadado (foi lido do CSV, se existir): o metadado deveria registrar N e REPS"
      alerts=$((alerts + 1))
    fi
    if [[ ( "$mode" == *gpu* ) && ( -z "$cvd" || "$cvd" == "none" ) ]]; then
      echo "- \`CUDA_VISIBLE_DEVICES\` vazio: dispositivo não comprovado"
      alerts=$((alerts + 1))
    fi
    if [[ ! -f "$csv" ]]; then
      echo "- sem CSV de métricas para este job"
      alerts=$((alerts + 1))
    fi
    [[ "$alerts" -eq 0 ]] && echo "- nenhum alerta automático"
    echo
    echo "**Classificação de evidência**: preencher manualmente (LOCAL / SLURM-CPU / SLURM-GPU / SLURM-MULTI-GPU) e confirmar janela controlada."
    echo
  done

  echo "## Limitações a declarar"
  echo
  echo "- Nó compartilhado não equivale a janela controlada."
  echo "- Tempo de kernel e tempo end-to-end não são intercambiáveis."
  echo "- Multi-GPU no mesmo nó não mede escalonamento distribuído."
  echo "- Resultado sem metadados não é evidência."
}

if [[ -n "$OUT" ]]; then
  mkdir -p "$(dirname "$OUT")"
  emit > "$OUT"
  echo "relatório escrito em $OUT" >&2
else
  emit
fi
