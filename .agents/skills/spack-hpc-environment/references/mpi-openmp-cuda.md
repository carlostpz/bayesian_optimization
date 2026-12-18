# MPI, OpenMP, CUDA e ROCm

Referência das fases F3–F6 quando há paralelismo ou acelerador.

## 1. Escolher o modelo antes do pacote

| Necessidade | Modelo | Consequência técnica |
|---|---|---|
| Um nó, memória compartilhada | OpenMP / threads | `OMP_NUM_THREADS`, afinidade, BLAS com `threads=openmp` |
| Vários nós | MPI | MPI compatível com o launcher do cluster, `--ntasks`, rede |
| Uma GPU | CUDA/HIP | toolkit externo, `cuda_arch`, transferência H2D/D2H |
| Duas ou mais GPUs no mesmo nó | CUDA multi-device ou MPI local | divisão explícita do trabalho; não é escalonamento entre nós |
| Vários nós com GPUs | MPI + CUDA aware | exige MPI com suporte a GPU e configuração do scheduler |

Não imponha MPI quando o problema cabe em um nó. MPI adiciona variáveis, desempenho
variável e falhas de runtime que precisam de validação própria.

## 2. OpenMP: variáveis que realmente controlam

```bash
export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-8}"
export OMP_PROC_BIND=close
export OMP_PLACES=cores
export OPENBLAS_NUM_THREADS="$OMP_NUM_THREADS"   # se BLAS usa OpenMP
```

- Sem `threads=openmp` no OpenBLAS, `OMP_NUM_THREADS` não governa o BLAS e os tempos
  deixam de ser comparáveis.
- Ferramentas como NumPy/PyTorch podem abrir pools próprios (`OMP_NUM_THREADS`,
  `MKL_NUM_THREADS`, `OPENBLAS_NUM_THREADS`); fixe todas as que se aplicam.
- Oversubscription (threads > cpus alocadas) degrada o resultado sem avisar.

## 3. MPI no ambiente Spack

```yaml
specs:
- openmpi@4.1.6 %gcc@8.5.0
```

Verificações obrigatórias:

1. O MPI usado no build é o **mesmo** que o launcher do cluster espera. Confirme com a
   documentação local antes de escolher OpenMPI ou MPICH.
2. Toda a árvore usa a mesma implementação (`unify: true` ajuda).
3. `mpirun`/`mpiexec` dentro de job Slurm normalmente é substituído por `srun`; usar
   ambos pode duplicar o lançamento. Teste com 2 tarefas antes de escalar.
4. Com GPUs, MPI precisa de suporte a CUDA (`+cuda`) e variável de "CUDA aware"
   conforme a implementação; não presuma que funciona só por compilar.

Teste mínimo:

```bash
srun --ntasks=2 --cpus-per-task=1 ./mpi_smoke
# esperado: 2 ranks distintos, cada um reportando hostname e rank
```

## 4. CUDA como externo

```yaml
packages:
  cuda:
    externals:
    - spec: cuda@12.4.1
      prefix: /opt/inst/cuda-12.4.1-<hash>
    buildable: false
```

Regras:

- Externo **não entra na view**; exporte `CUDAToolkit_ROOT`, `CUDA_HOME`, `PATH`,
  `LD_LIBRARY_PATH` a partir do `spack.lock`.
- Versão do toolkit ≤ versão suportada pelo driver. Verificar, não estimar.
- Uma única instalação de CUDA por ambiente. Duas versões no mesmo `LD_LIBRARY_PATH`
  produzem erro de símbolo em runtime.
- `nvcc` explícito no CMake: `-DCMAKE_CUDA_COMPILER="$CUDA_PREFIX/bin/nvcc"`.

## 5. Arquitetura CUDA

```bash
nvidia-smi --query-gpu=name,compute_cap,driver_version --format=csv
```

| GPU | compute capability | `CMAKE_CUDA_ARCHITECTURES` |
|---|---|---|
| NVIDIA A2 | 8.6 | `86` |
| A100 | 8.0 | `80` |
| V100 | 7.0 | `70` |
| T4 | 7.5 | `75` |

Confirme o valor real no cluster; tabela acima é referência geral. Compilar para
arquitetura errada pode rodar (compatibilidade binária parcial) ou falhar — em ambos os
casos a medição é inválida.

## 6. Medição com GPU: o que separar

Sempre reportar separadamente:

- tempo de **kernel** (cálculo);
- tempo **end-to-end** (H2D + kernel + D2H);
- erro absoluto máximo contra referência CPU.

Speedup de kernel não é speedup de aplicação. Um speedup de 7× no kernel pode virar
4× end-to-end quando as transferências dominam. Não apresente um como o outro.

Para multi-GPU: divisor de linhas em **um nó** não mede escalonamento distribuído.
Se o modo multi-GPU não instrumenta end-to-end, escreva "não reportado", não estime.

## 7. ROCm/HIP (quando aplicável)

- Pacote `hip`/`rocm-*` do repositório; verifique `spack info hip` para variantes.
- Compatibilidade kernel × ROCm é tão crítica quanto driver × CUDA; leia a matriz
  oficial e registre versões.
- `hipcc` é o compilador; `CMAKE_HIP_COMPILER` equivalente ao `CMAKE_CUDA_COMPILER`.
- Não há garantia de portabilidade direta CUDA → HIP; código com cuBLAS exige camada
  de tradução (hipBLAS) e validação numérica própria.

## 8. Checklist de validação paralela

- [ ] Nº de threads/tarefas explícito e registrado.
- [ ] Afinidade configurada (`OMP_PROC_BIND`/`--cpu-bind`).
- [ ] Mesmo binário em todas as configurações comparadas.
- [ ] Warm-up descartado e mediana reportada.
- [ ] Metadados (nó, job, GPUs visíveis, toolkit, driver) gravados.
- [ ] Erro numérico medido contra referência confiável.
- [ ] Condição de compartilhamento do nó registrada como limitação.
