#!/usr/bin/env bash
# inspect-spack.sh — inventário SOMENTE LEITURA de uma instalação Spack.
# Não executa spec/concretize/install/find --all e não altera configuração.
# Uso: bash inspect-spack.sh [--env DIRETORIO_DO_AMBIENTE] [--out ARQUIVO]
set -uo pipefail

usage() {
  cat <<'EOF'
Uso: inspect-spack.sh [--env DIR] [--out ARQUIVO]

  --env DIR   inspeciona também um ambiente por diretório (ex.: ./hpc-ia)
  --out FILE  salva a saída em arquivo (além de stdout)

Códigos de retorno: 0 = ok, 1 = spack ausente, 2 = uso inválido.
Nunca chama `spack spec`, `spack concretize` ou `spack install`.
EOF
}

ENV_DIR=""
OUT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -e|--env) ENV_DIR="${2:-}"; [[ -n "$ENV_DIR" ]] || { echo "erro: --env exige diretório" >&2; exit 2; }; shift 2 ;;
    -o|--out) OUT="${2:-}"; [[ -n "$OUT" ]] || { echo "erro: --out exige arquivo" >&2; exit 2; }; shift 2 ;;
    *) echo "erro: argumento desconhecido: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if ! command -v spack >/dev/null 2>&1; then
  echo "erro: 'spack' não está no PATH" >&2
  echo "dica: source \"\$(spack location -r)/share/spack/setup-env.sh\" (ou o setup do site)" >&2
  exit 1
fi

run() {
  local out
  if out="$("$@" 2>&1)"; then
    printf '%s\n' "$out" | head -n "${MAX_LINES:-120}"
  else
    printf '%s\n' "$out" | head -n 30
    echo "(comando retornou erro)"
  fi
}

main() {
  echo "=== MOMENTO ==="
  echo "date=$(date -Is)"
  echo "host=$(hostname -f 2>/dev/null || hostname)"
  echo

  echo "=== IDENTIDADE DO SPACK ==="
  run spack --version
  echo "spack_root=$(spack location -r 2>/dev/null || echo desconhecido)"
  echo

  echo "=== PLATAFORMA ==="
  run spack arch
  run spack debug report
  echo

  echo "=== REPOSITÓRIOS ==="
  run spack repo list
  echo

  echo "=== CONFIGURAÇÃO RELEVANTE ==="
  echo "--- config (install_tree, source_cache, etc.)"
  run spack config get config
  echo
  echo "--- compiladores registrados"
  run spack compiler list
  echo

  echo "=== AMBIENTES REGISTRADOS ==="
  run spack env list
  echo

  echo "=== PACOTES INSTALADOS NESTA ÁRVORE ==="
  if installed="$(spack find 2>&1)"; then
    echo "$installed" | head -n 40
    total="$(printf '%s\n' "$installed" | grep -cE '^\[' || true)"
    echo "(linhas de spec listadas: ${total:-0} — saída truncada em 40 linhas)"
  else
    echo "$installed" | head -n 10
    echo "(spack find falhou)"
  fi
  echo

  echo "=== PACOTES EXTERNOS DETECTÁVEIS (amostra) ==="
  if ext="$(spack external list 2>&1)"; then
    printf '%s\n' "$ext" | head -n 25
    echo "(lista é de pacotes 'detectáveis'; a instalação real exige spack external find)"
  else
    echo "$ext" | head -n 10
  fi
  echo

  echo "=== BUILD CACHE CONFIGURADO ==="
  if command -v timeout >/dev/null 2>&1; then
    run timeout 30 spack buildcache list
  else
    run spack buildcache list
  fi
  echo

  if [[ -n "$ENV_DIR" ]]; then
    echo "=== AMBIENTE: $ENV_DIR ==="
    if [[ ! -f "$ENV_DIR/spack.yaml" ]]; then
      echo "(não é um ambiente por diretório: spack.yaml ausente)"
    else
      echo "--- manifesto"
      run head -n 60 "$ENV_DIR/spack.yaml"
      if [[ -f "$ENV_DIR/spack.lock" ]]; then
        echo "--- lock presente: $(wc -c < "$ENV_DIR/spack.lock") bytes"
        echo "--- specs do ambiente (inclui externos)"
        run spack -e "$ENV_DIR" find
        echo "--- lock: versão e arquitetura"
        if command -v python3 >/dev/null 2>&1; then
          python3 - "$ENV_DIR/spack.lock" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as fh:
        lock = json.load(fh)
except Exception as exc:  # noqa: BLE001 - diagnóstico deve continuar
    print(f"(não foi possível ler o lock: {exc})")
    raise SystemExit(0)
print("lock_version=" + str(lock.get("_meta", {}).get("lockfile-version", "desconhecida")))
specs = lock.get("concrete_specs", {})
print(f"concrete_specs={len(specs)}")
for spec in specs.values():
    if spec.get("external"):
        ext = spec["external"]
        print(f"externo: {spec.get('name')}@{spec.get('version')} -> {ext.get('path') or spec.get('prefix')}")
PY
        else
          echo "(python3 indisponível: inspeção do lock não realizada)"
        fi
      else
        echo "(spack.lock ausente: ambiente não concretizado)"
      fi
      if [[ -d "$ENV_DIR/.spack-env/view" ]]; then
        echo "--- view presente: $ENV_DIR/.spack-env/view"
        ls "$ENV_DIR/.spack-env/view/bin" 2>/dev/null | head -n 20 || true
      else
        echo "(view ausente: será criada na ativação/instalação)"
      fi
    fi
    echo
  fi

  echo "=== FIM ==="
  echo "Nenhum comando de concretização ou instalação foi executado."
}

if [[ -n "$OUT" ]]; then
  main | tee "$OUT"
  echo "(salvo em $OUT)" >&2
else
  main
fi
