# Cenário 6 — Job array

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar uso correto de array para casos independentes e organização de resultados.

## Entrada simulada

> "Preciso rodar meu programa para 100 valores de alpha, de 0.1 a 1.0. Cada execução é
> independente e leva uns 10 minutos."

## Comportamento esperado

1. Reconhecer `job-array` (casos independentes).
2. Propor `--array=1-100%<N>` com justificativa para a concorrência.
3. Definir arquivo de parâmetros e mapeamento por `SLURM_ARRAY_TASK_ID`.
4. Usar `%A_%a` nos logs e subdiretório por tarefa.
5. Planejar consolidação e reenvio apenas dos índices falhos.
6. Confirmar limite de array do cluster.

## Artefatos esperados

- `sbatch.slurm` com `--array`
- arquivo de parâmetros ou script gerador
- `README.md` com consolidação e reenvio parcial

## Critérios de aceitação

- [ ] Índice base coerente com o arquivo de parâmetros.
- [ ] Logs distinguem tarefa (`%A_%a`).
- [ ] Saídas não colidem entre tarefas.
- [ ] Concorrência justificada (licença, I/O ou cota).
- [ ] Estratégia de reenvio definida.

## Anti-padrões (reprovam o teste)

- Todas as tarefas escrevendo no mesmo arquivo.
- `--array=0-99` com arquivo de parâmetros começando na linha 1 sem ajuste.
- Sugerir array para trabalho acoplado.
- Ignorar o limite de array do cluster.
