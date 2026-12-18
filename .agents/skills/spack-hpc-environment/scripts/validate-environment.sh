#!/usr/bin/env bash
# validate-environment.sh — smoke tests de um ambiente Spack.
# NÃO instala nada, NÃO concretiza, NÃO submete job.
# Testes de GPU só executam dentro de alocação Slurm existente (SLURM_JOB_ID definido).
# Uso: bash validate-environment.sh [DIR_DO_AMBIENTE] [--log ARQUIVO] [--mpi]
set -uo pipefail

ENV_DIR=""
LOG=""
RUN_MPI=0

usage() {
  cat <<'EOF'
Uso: validate-environment.sh [DIR_DO_AMBIENTE] [--log ARQUIVO] [--mpi]

  DIR_DO_AMBIENTE  diretório com spack.yaml/spack.lock (padrão: ./hpc-ia)
  --log ARQUIVO    grava a execução completa
  --mpi            habilita teste MPI local com 2 ranks (opt-in; pode ser
                   proibido pela política do nó de login)

Códigos: 0 = tudo aprovado, 1 = houve reprovação, 2 = uso inválido,
         3 = pré-requisito ausente (ambiente/view), 4 = apenas pendências/skips.

Não execute em nó de cálculo sem necessidade: os testes são leves e devem rodar
no nó de login. Teste de CUDA requer alocação prévia (srun/salloc) e será apenas
listado como PENDENTE caso não exista alocação.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --log) LOG="${2:-}"; [[ -n "$LOG" ]] || { echo "erro: --log exige arquivo" >&2; exit 2; }; shift 2 ;;
    --mpi) RUN_MPI=1; shift ;;
    -*) echo "erro: opção desconhecida: $1" >&2; usage >&2; exit 2 ;;
    *) ENV_DIR="$1"; shift ;;
  esac
done

ENV_DIR="${ENV_DIR:-./hpc-ia}"
REAL_ENV="$(cd "$ENV_DIR" 2>/dev/null && pwd)" || {
  echo "erro: diretório do ambiente não encontrado: $ENV_DIR" >&2
  exit 3
}
VIEW="$REAL_ENV/.spack-env/view"

if [[ -n "$LOG" ]]; then
  mkdir -p "$(dirname "$LOG")"
  exec > >(tee -a "$LOG") 2>&1
fi

PASS=0
FAIL=0
SKIP=0
PENDING=0

pass()  { PASS=$((PASS + 1));    echo "[APROVADO]       $*"; }
fail()  { FAIL=$((FAIL + 1));    echo "[REPROVADO]      $*"; }
skip()  { SKIP=$((SKIP + 1));    echo "[NAO EXECUTADO]  $*"; }
pend()  { PENDING=$((PENDING + 1)); echo "[PENDENTE]       $*"; }

have() { command -v "$1" >/dev/null 2>&1; }

TMPDIR_TEST="$(mktemp -d "${TMPDIR:-/tmp}/spack-validate.XXXXXX")"
cleanup() { rm -rf "$TMPDIR_TEST"; }
trap cleanup EXIT INT TERM

echo "=== Validação de ambiente Spack ==="
echo "date=$(date -Is)"
echo "host=$(hostname -f 2>/dev/null || hostname)"
echo "env=$REAL_ENV"
echo "view=$VIEW"
echo

# ---------- 1. Pré-requisitos ----------
echo "--- Pré-requisitos"
for f in spack.yaml spack.lock; do
  if [[ -f "$REAL_ENV/$f" ]]; then
    pass "$f presente"
  else
    fail "$f ausente em $REAL_ENV"
  fi
done

if [[ ! -d "$VIEW" ]]; then
  pend "view ausente — ative o ambiente e instale antes de validar:"
  echo "         source \"\$(spack location -r)/share/spack/setup-env.sh\""
  echo "         spack env activate \"$REAL_ENV\" && spack -e \"$REAL_ENV\" install"
  echo
  echo "resumo: aprovado=$PASS reprovado=$FAIL pendente=$PENDING nao_executado=$SKIP"
  exit 3
fi
pass "view presente"

echo

# ---------- 2. Conteúdo da view ----------
echo "--- Conteúdo da view"
for sub in bin include lib lib64; do
  if [[ -d "$VIEW/$sub" ]]; then
    count="$(find "$VIEW/$sub" -maxdepth 1 -mindepth 1 2>/dev/null | wc -l)"
    pass "view/$sub contém $count entradas"
  else
    skip "view/$sub não existe"
  fi
done
echo

# ---------- 3. BLAS (openblas) ----------
echo "--- BLAS via openblas"
BLAS_LIB=""
for cand in "$VIEW/lib/libopenblas.so" "$VIEW/lib64/libopenblas.so"; do
  [[ -e "$cand" ]] && BLAS_LIB="$cand" && break
done

if [[ -n "$BLAS_LIB" && -f "$VIEW/include/cblas.h" ]] && have gcc; then
  cat > "$TMPDIR_TEST/blas_smoke.c" <<'C'
#include <math.h>
#include <stdio.h>
#include <cblas.h>

int main(void) {
    const int n = 8;
    float a[64], b[64], c[64] = {0};
    for (int i = 0; i < n * n; ++i) {
        a[i] = (float)((i % 5) - 2) * 0.25f;
        b[i] = (float)((i % 3) - 1) * 0.5f;
    }
    cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans,
                n, n, n, 1.0f, a, n, b, n, 0.0f, c, n);

    double max_err = 0.0;
    for (int i = 0; i < n; ++i) {
        for (int j = 0; j < n; ++j) {
            double ref = 0.0;
            for (int k = 0; k < n; ++k) ref += (double)a[i * n + k] * (double)b[k * n + j];
            double err = fabs(ref - (double)c[i * n + j]);
            if (err > max_err) max_err = err;
        }
    }
    printf("sgemm_ok max_abs_error=%.3e\n", max_err);
    return (max_err < 1e-3) ? 0 : 1;
}
C
  if gcc -O2 -I"$VIEW/include" "$TMPDIR_TEST/blas_smoke.c" -o "$TMPDIR_TEST/blas_smoke" \
       -L"$(dirname "$BLAS_LIB")" -lopenblas -Wl,-rpath,"$(dirname "$BLAS_LIB")" -lm; then
    if "$TMPDIR_TEST/blas_smoke"; then
      pass "sgemm compilou, linkou e o resultado confere"
    else
      fail "sgemm executou com erro numérico acima da tolerância"
    fi
  else
    fail "não foi possível compilar/linkar contra openblas da view"
  fi
else
  skip "openblas/cblas.h/gcc indisponíveis para o teste BLAS"
fi
echo

# ---------- 4. OpenMP ----------
echo "--- OpenMP"
if have gcc; then
  cat > "$TMPDIR_TEST/omp_smoke.c" <<'C'
#include <stdio.h>
#ifdef _OPENMP
#include <omp.h>
#endif
int main(void) {
#ifdef _OPENMP
    int n = 0;
    #pragma omp parallel
    { n = omp_get_num_threads(); }
    printf("openmp_ok threads=%d\n", n);
    return 0;
#else
    printf("openmp_indisponivel\n");
    return 0;
#endif
}
C
  if gcc -O2 -fopenmp "$TMPDIR_TEST/omp_smoke.c" -o "$TMPDIR_TEST/omp_smoke" 2>/dev/null; then
    out="$("$TMPDIR_TEST/omp_smoke")"
    case "$out" in
      openmp_ok*threads=1) skip "OpenMP presente, mas apenas 1 thread (OMP_NUM_THREADS não definido)" ;;
      openmp_ok*) pass "$out" ;;
      *) skip "OpenMP não habilitado no compilador: $out" ;;
    esac
  else
    skip "compilador não aceitou -fopenmp"
  fi
else
  skip "gcc indisponível"
fi
echo

# ---------- 5. Ferramentas de build ----------
echo "--- Ferramentas de build"
for tool in cmake ninja; do
  if [[ -x "$VIEW/bin/$tool" ]]; then
    pass "view/bin/$tool presente ($("$VIEW/bin/$tool" --version 2>/dev/null | head -n 1))"
  else
    skip "view/bin/$tool ausente"
  fi
done
echo

# ---------- 6. Python (se existir na view) ----------
echo "--- Python"
PY_BIN=""
for cand in "$VIEW/bin/python3" "$VIEW/bin/python"; do
  [[ -x "$cand" ]] && PY_BIN="$cand" && break
done
if [[ -n "$PY_BIN" ]]; then
  if "$PY_BIN" -c 'import sys; print("python_ok", sys.version.split()[0])'; then
    pass "interpretador do ambiente executa"
  else
    fail "interpretador do ambiente falhou ao iniciar"
  fi
else
  skip "sem python na view"
fi
echo

# ---------- 7. MPI (opt-in) ----------
echo "--- MPI"
if [[ "$RUN_MPI" -eq 1 ]]; then
  MPI_CC=""
  for cand in "$VIEW/bin/mpicc" "$VIEW/bin/mpicxx"; do
    [[ -x "$cand" ]] && MPI_CC="$cand" && break
  done
  if [[ -n "$MPI_CC" ]] && have mpirun; then
    cat > "$TMPDIR_TEST/mpi_smoke.c" <<'C'
#include <mpi.h>
#include <stdio.h>
int main(int argc, char **argv) {
    MPI_Init(&argc, &argv);
    int rank = -1, size = 0;
    MPI_Comm_rank(MPI_COMM_WORLD, &rank);
    MPI_Comm_size(MPI_COMM_WORLD, &size);
    printf("rank=%d size=%d\n", rank, size);
    MPI_Finalize();
    return 0;
}
C
    if "$MPI_CC" "$TMPDIR_TEST/mpi_smoke.c" -o "$TMPDIR_TEST/mpi_smoke"; then
      if out="$(timeout 60 mpirun -np 2 "$TMPDIR_TEST/mpi_smoke" 2>&1)"; then
        printf '%s\n' "$out"
        if printf '%s\n' "$out" | grep -q 'size=2'; then
          pass "2 ranks MPI executaram"
        else
          fail "MPI executou, mas não reportou 2 ranks"
        fi
      else
        printf '%s\n' "$out" | head -n 10
        fail "execução MPI local falhou (política do nó pode proibir mpirun)"
      fi
    else
      fail "compilação MPI falhou"
    fi
  else
    skip "mpicc/mpirun não disponíveis na view/PATH"
  fi
else
  skip "teste MPI desabilitado (use --mpi)"
fi
echo

# ---------- 8. CUDA ----------
echo "--- CUDA"
CUDA_PREFIX=""
if command -v python3 >/dev/null 2>&1 && [[ -f "$REAL_ENV/spack.lock" ]]; then
  CUDA_PREFIX="$(python3 - "$REAL_ENV/spack.lock" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as fh:
        lock = json.load(fh)
except Exception:
    raise SystemExit(0)
for spec in lock.get("concrete_specs", {}).values():
    if spec.get("name") == "cuda":
        prefix = spec.get("prefix") or (spec.get("external") or {}).get("path")
        if prefix:
            print(prefix)
            break
PY
)"
fi

if [[ -n "$CUDA_PREFIX" && -x "$CUDA_PREFIX/bin/nvcc" ]]; then
  pass "nvcc encontrado: $("$CUDA_PREFIX/bin/nvcc" --version 2>/dev/null | tail -n 1)"
  if [[ -n "${SLURM_JOB_ID:-}" ]] && have nvidia-smi; then
    cat > "$TMPDIR_TEST/cuda_smoke.cu" <<'CU'
#include <cstdio>
#include <cuda_runtime.h>
int main(void) {
    int n = 0;
    cudaError_t st = cudaGetDeviceCount(&n);
    if (st != cudaSuccess) { printf("cuda_erro=%s\n", cudaGetErrorString(st)); return 1; }
    printf("cuda_ok devices=%d\n", n);
    return (n > 0) ? 0 : 1;
}
CU
    if "$CUDA_PREFIX/bin/nvcc" -o "$TMPDIR_TEST/cuda_smoke" "$TMPDIR_TEST/cuda_smoke.cu"; then
      if out="$(timeout 60 "$TMPDIR_TEST/cuda_smoke")"; then
        printf '%s\n' "$out"
        pass "runtime CUDA visível na alocação"
      else
        printf '%s\n' "$out" | head -n 5
        fail "runtime CUDA não encontrou dispositivo"
      fi
    else
      fail "compilação CUDA falhou"
    fi
  else
    pend "sem alocação Slurm (SLURM_JOB_ID ausente) — não executar CUDA no nó de login"
    echo "         após alocar/receber nó: bash $0 $REAL_ENV"
  fi
else
  pend "externo CUDA não resolvido a partir do spack.lock (ou nvcc ausente)"
fi
echo

# ---------- 9. Resumo ----------
echo "=== Resumo ==="
echo "aprovado=$PASS reprovado=$FAIL pendente=$PENDING nao_executado=$SKIP"
echo "Data: $(date -Is) | Nó: $(hostname -f 2>/dev/null || hostname)"

if [[ "$FAIL" -gt 0 ]]; then
  exit 1
elif [[ "$PENDING" -gt 0 ]]; then
  exit 4
elif [[ "$PASS" -eq 0 ]]; then
  exit 3
fi
exit 0
