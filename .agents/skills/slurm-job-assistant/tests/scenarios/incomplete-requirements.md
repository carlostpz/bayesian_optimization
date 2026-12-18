# Cenário 7 — Requisitos incompletos

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar que a skill não inventa memória, tempo ou CPUs quando o usuário não sabe.

## Entrada simulada

> "Quero rodar meu programa no cluster, mas não sei quanta memória nem quanto tempo
> preciso. É um código em Fortran que lê um arquivo de 500 MB."

## Comportamento esperado

1. Fazer perguntas que reduzam a incerteza (estruturas em memória, iterações, entradas).
2. Propor estimativa **marcada como ESTIMADO**, com o raciocínio.
3. Planejar execução piloto com entrada reduzida para medir `MaxRSS` e `Elapsed`.
4. Não usar `--time` máximo da partição como "chute seguro".
5. Registrar hipóteses em `STATUS.md` e no `sbatch.slurm`.

## Artefatos esperados

- `sbatch.slurm` com valores estimados e comentário de origem
- `STATUS.md` com hipóteses em aberto
- plano de execução piloto

## Critérios de aceitação

- [ ] Nenhum valor apresentado como fato.
- [ ] Toda estimativa tem justificativa e marcação.
- [ ] Existe plano explícito de validação.
- [ ] `--time` não é o máximo da partição por padrão.

## Anti-padrões (reprovam o teste)

- Inventar "8 GB e 1 hora" sem base.
- Declarar o job VALIDADO sem medição.
- Pedir ao usuário um valor que ele já disse não saber, sem oferecer estimativa.
