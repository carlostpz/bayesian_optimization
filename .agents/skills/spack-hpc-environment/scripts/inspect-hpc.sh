#!/usr/bin/env bash
# inspect-hpc.sh — inventário SOMENTE LEITURA da infraestrutura HPC.
# Não instala, não altera configuração, não executa benchmark.
# Uso: bash inspect-hpc.sh [--out ARQUIVO]
set -uo pipefail

usage() {
  cat <<'EOF'
Uso: inspect-hpc.sh [--out ARQUIVO]

Executa apenas comandos de leitura. Saída padrão: stdout.
Códigos de retorno: 0 = ok, 2 = uso inválido.

Observação: rode no nó de login. Em nó de cálculo, alguns itens
(scontrol/sinfo) podem não estar disponíveis e aparecerão como "indisponível".
EOF
}

OUT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -o|--out) OUT="${2:-}"; [[ -n "$OUT" ]] || { echo "erro: --out exige arquivo" >&2; exit 2; }; shift 2 ;;
    *) echo "erro: argumento desconhecido: $1" >&2; usage >&2; exit 2 ;;
  esac
done

have() { command -v "$1" >/dev/null 2>&1; }

run() {
  local out
  if out="$("$@" 2>&1)"; then
    printf '%s\n' "$out" | head -n "${MAX_LINES:-200}"
  else
    printf '%s\n' "$out" | head -n 40
    echo "(comando retornou erro)"
  fi
}

main() {
  echo "=== HOST / MOMENTO ==="
  echo "date=$(date -Is)"
  echo "user=${USER:-desconhecido}"
  run hostname -f
  echo

  echo "=== SISTEMA OPERACIONAL ==="
  run uname -a
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    run head -n 12 /etc/os-release
  else
    echo "(sem /etc/os-release)"
  fi
  echo

  echo "=== ARQUITETURA / CPU ==="
  if have lscpu; then
    lscpu 2>&1 | head -n 35
  else
    echo "(lscpu indisponível)"
  fi
  echo

  echo "=== MEMÓRIA ==="
  if have free; then run free -h; else echo "(free indisponível)"; fi
  echo

  echo "=== ARMAZENAMENTO ==="
  if have df; then
    df -h "${HOME:-/}" 2>&1 | head -n 5
    df -h /tmp 2>&1 | head -n 3
  else
    echo "(df indisponível)"
  fi
  echo

  echo "=== GPU (NVIDIA) ==="
  if have nvidia-smi; then
    nvidia-smi -L 2>&1 | head -n 20
    nvidia-smi --query-gpu=index,name,uuid,driver_version,compute_cap,memory.total \
      --format=csv,noheader 2>&1 | head -n 20
  else
    echo "(nvidia-smi indisponível neste nó)"
  fi
  echo

  echo "=== GPU (AMD/ROCm) ==="
  if have rocm-smi; then
    rocm-smi --showproductname --showdriverversion 2>&1 | head -n 20
  else
    echo "(rocm-smi indisponível)"
  fi
  echo

  echo "=== SLURM ==="
  if have sinfo; then
    run sinfo -N -o "%N %P %t %c %m %G"
    if have scontrol; then
      for part in $(sinfo -h -o "%P" 2>/dev/null | tr -d '*'); do
        echo "--- partição: $part"
        scontrol show partition "$part" 2>&1 | head -n 20 || true
      done
    fi
  else
    echo "(slurm indisponível neste nó)"
  fi
  echo

  echo "=== NFS / MONTAGENS ==="
  if have findmnt; then
    findmnt -t nfs,nfs4,lustre 2>&1 | head -n 20 || echo "(sem montagens de rede)"
  else
    echo "(findmnt indisponível)"
  fi
  echo

  echo "=== FIM ==="
  echo "Nenhum comando de escrita, concretização ou instalação foi executado."
}

if [[ -n "$OUT" ]]; then
  main | tee "$OUT"
  echo "(salvo em $OUT)" >&2
else
  main
fi
