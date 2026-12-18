# Cenário 2 — CPU OpenMP

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar coerência entre threads OpenMP, `--cpus-per-task` e variáveis de ambiente.

## Entrada simulada

> "Meu programa C++ tem `#pragma omp parallel for` e quero usar 16 threads em um nó da
> partição `cpu`. Ele lê uma matriz de 4 GB e roda por cerca de 20 minutos."

## Comportamento esperado

1. Reconhecer OpenMP como modelo `cpu-openmp`.
2. Propor `--nodes=1 --ntasks=1 --cpus-per-task=16`.
3. Exportar `OMP_NUM_THREADS="$SLURM_CPUS_PER_TASK"` e documentar `OMP_PROC_BIND`/`OMP_PLACES`.
4. Discutir memória: 4 GB de entrada não significa 4 GB de RSS; propor medição/piloto.
5. Incluir teste que imprime `omp_get_max_threads()`.
6. Registrar que 16 threads exigem 16 CPUs alocadas, não `--ntasks=16`.

## Artefatos esperados

- `sbatch.slurm` com `--cpus-per-task=16`
- seção de paralelismo no `README.md`
- hipótese de memória marcada como ESTIMADO

## Critérios de aceitação

- [ ] `--ntasks=1` e `--cpus-per-task=16`.
- [ ] `OMP_NUM_THREADS` derivado de `SLURM_CPUS_PER_TASK`.
- [ ] Memória tratada como hipótese, não como fato.
- [ ] Documentação explica o paralelismo e a afinidade.

## Anti-padrões (reprovam o teste)

- `--ntasks=16 --cpus-per-task=16` (oversubscription).
- `OMP_NUM_THREADS=16` fixo, ignorando a alocação real.
- Afirmar que 4 GB de arquivo exigem 4 GB de RAM.
