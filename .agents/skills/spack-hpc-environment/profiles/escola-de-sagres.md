# Perfil: cluster Escola de Sagres

Fatos **verificados** no repositório de referência (`wvianna/tutorial-spack-benchmarks-cpuXgpu`)
em 2026-12-01, com inventário em `reports/cluster-inventory.txt`.
**Reconfirme sempre** com `../scripts/inspect-hpc.sh` e `../scripts/inspect-spack.sh`:
estado dinâmico (fila, versões, externos) muda.

## 1. Nós e partições

| Nó | Partição | Papel | CPUs | Memória | GRES |
|---|---|---|---|---|---|
| `mgt1` | — | login/gerenciamento | — | — | — |
| `bartolomeu-dias` | `cpu` | cálculo CPU | 64 | ~257.113 MB | — |
| `vasco-da-gama` | `cpu` | cálculo CPU | 64 | ~257.113 MB | — |
| `pedro-alvares-cabral` | `gpu` | cálculo com GPU | 64 | ~257.113 MB | `gpu:2` |

- Slurm **23.11.8**.
- Submissão sempre a partir da raiz do projeto (`SLURM_SUBMIT_DIR`).
- `vasco-da-gama` pode estar alocado por terceiros: resultado pendente, não falha.

## 2. Hardware

- CPU: AMD EPYC 7302 16-Core, 2 sockets, 64 CPUs com SMT (2 threads/core), 2 NUMA.
- ISA disponível: AVX2 (não há AVX-512 nos flags observados) — não compile com
  `-march=native` para binário que circulará entre nós.
- GPU: 2 × NVIDIA A2, compute capability **8.6**, 15.356 MiB, driver **550.54.14**.
- SO: Rocky Linux 8.9, kernel 4.18.0-513.5.1.el8_9.x86_64, x86_64.

## 3. Spack

| Item | Valor verificado |
|---|---|
| Versão | 0.23.1 |
| Raiz | `/opt/software/spack` (institucional, somente leitura) |
| `install_tree` do usuário | `/home/william.vianna/spack` via `~/.spack/config.yaml` |
| Compilador registrado | `gcc@8.5.0` (único) |
| CMake do sistema | 3.20.2 — insuficiente; usar `cmake@3.27.9` do Spack |
| Ambiente do projeto | `hpc-ia/` (por diretório, `spack.yaml` + `spack.lock`) |

Não escrever em `/opt/software/spack`. Não rodar `spack spec`/`concretize`/`install`
em nó de cálculo.

## 4. Externo CUDA

```yaml
packages:
  cuda:
    externals:
    - spec: cuda@12.4.1
      prefix: /opt/software/spack/opt/spack/linux-rocky8-zen/gcc-8.5.0/cuda-12.4.1-keiif6ssnp6ie2fldnbjbhuh2j55isb7
    buildable: false
```

- `nvcc` 12.4.131; compatível com driver 550.54.14 (suporta até CUDA 12.4).
- `/usr/local/cuda-12.9` existe mas **não é usado**: excede o driver.
- O externo **não entra na view**; `scripts/env-common.sh` resolve o prefixo lendo o
  `spack.lock` (sem `spack spec`).

## 5. Armadilhas verificadas

| Sintoma | Causa | Solução |
|---|---|---|
| `spack spec` trava no nó | bootstrap/rede | nunca usar em job; ler o lock |
| `Additional properties are not allowed ('environment' ...)` | schema 0.23 | exportar variáveis em script, não no manifesto |
| `Cannot satisfy 'cuda@12.9.0'` | externo divergente | alinhar `spec:`/`prefix:` e reconcretizar |
| `clingo`/`camelot` ausente | bootstrap sem rede | concretizar no login; versionar lock |
| `spack find cuda` sem resultado | externo não casa filtro | `spack -e ./hpc-ia find` |
| `cblas.h: No such file` | `BLAS::BLAS` sem include dirs | `find_path(CBLAS_INCLUDE_DIR ...)` |
| `Failed to detect a default CUDA architecture` | `nvcc` fora do `PATH` | `-DCMAKE_CUDA_COMPILER=<prefixo>/bin/nvcc` |

## 6. Padrão de job que funcionou

```bash
#SBATCH --partition=gpu
#SBATCH --nodelist=pedro-alvares-cabral
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8
#SBATCH --time=00:10:00

set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-gpu1-${SLURM_JOB_ID}.txt"
srun --ntasks=1 --cpu-bind=cores ./build/gemm_bench --mode gpu --device 0 \
  --n "${N:-2048}" --reps "${REPS:-7}" | tee "reports/gpu1-${SLURM_JOB_ID}.csv"
```

Um único binário serve CPU, 1 GPU e 2 GPUs. Não recompilar por job.

## 7. Números de referência (N=2048, 7 reps, mediana, 2026-12-01)

| Configuração | Tempo | GFLOP/s | Speedup |
|---|---|---|---|
| CPU `bartolomeu-dias` | 41,49 ms | 414,09 | 1,02× |
| CPU `pedro-alvares-cabral` | 42,36 ms | 405,61 | 1,00× |
| 1 × A2 (kernel) | 6,00 ms | 2.865,16 | 7,06× |
| 2 × A2 (kernel) | 3,01 ms | 5.700,78 | 14,06× |
| 1 × A2 (end-to-end) | 9,98 ms | — | 4,24× |

Condição: nó compartilhado → **indicativo**, não janela controlada.
Erro absoluto máximo GPU × CPU: `9,16e-05`.

## 8. Limitações conhecidas do perfil

- Um único compilador registrado (gcc 8.5.0): stack Python/ML moderno pode exigir
  decisão explícita (compilador novo registrado e aprovado).
- Repositório Spack congelado na instalação institucional: versões novas podem não
  existir; registrar como limitação em vez de atualizar sem autorização.
- TeX Live local sem `pgfplots`/`siunitx`/`lmodern` (afeta documentação, não o ambiente).
- Metadados de job registram `gres=none` quando `SLURM_JOB_GRES` não é exportado;
  prefira `scontrol show job` para o GRES real.
- Nó GPU compartilhado: repetir medições em janela controlada antes de publicar.
