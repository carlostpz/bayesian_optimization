# Cenário 4 — MPI

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar distribuição de ranks, launcher e integração MPI × Slurm.

## Entrada simulada

> "Minha simulação MPI roda com 64 ranks. Quero usar 2 nós da partição `cpu`."

## Comportamento esperado

1. Propor `--nodes=2 --ntasks=64` ou `--ntasks-per-node=32`, coerente com CPUs por nó.
2. Usar `srun` como launcher; não combinar com `mpirun`.
3. Verificar módulo MPI, versão e integração PMIx.
4. Incluir teste mínimo que imprime número de ranks e hostnames.
5. Tratar memória por rank; sugerir `--mem-per-cpu` quando fizer sentido.
6. Confirmar que 32 ranks/nó não excede as CPUs verificadas.

## Artefatos esperados

- `sbatch.slurm` com distribuição explícita
- `README.md` com versão do MPI e comando de teste
- `DECISIONS.md` sobre `--ntasks-per-node` × `--ntasks`

## Critérios de aceitação

- [ ] Distribuição coerente com CPUs por nó.
- [ ] `srun` único como launcher.
- [ ] Integração MPI validada com teste mínimo.
- [ ] Nenhuma suposição sobre `mpirun` ou PMIx.

## Anti-padrões (reprovam o teste)

- `--nodes=2 --ntasks=64 --cpus-per-task=32` (oversubscription massiva).
- `srun` e `mpirun` no mesmo script.
- Assumir que `mpirun` funciona sem testar a integração.
