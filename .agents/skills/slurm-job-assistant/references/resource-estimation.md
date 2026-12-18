# Estimativa de recursos

Objetivo: propor `--nodes`, `--ntasks`, `--cpus-per-task`, `--mem` e `--time` defensáveis,
com hipóteses explícitas e um caminho de validação.

## 1. Princípio

Estimativa é **hipótese**, não configuração comprovada. Toda estimativa entra no job com
marca `ESTIMADO` e no `STATUS.md` como pendência de validação.

Ordem de preferência:

1. Medição anterior no mesmo cluster (cite o JobID).
2. Benchmark do próprio código com entrada reduzida.
3. Modelo analítico (complexidade × tamanho do problema × memória por elemento).
4. Analogia com aplicação semelhante — última opção, sempre marcada.

## 2. Memória

### Estimativa analítica

Liste as estruturas dominantes e calcule:

```text
memoria ≈ (estruturas persistentes) + (buffers de I/O) + (overhead do runtime)
```

Exemplo de raciocínio (não de valor): matriz densa `N×N` em `double` ocupa
`8·N²` bytes; duas cópias de trabalho dobram; um solver com fatoração pode exigir
múltiplo do original.

### Medição

```bash
/usr/bin/time -v ./programa      # Maximum resident set size
```

Em job real:

```bash
sacct -j <JOBID> --format=JobID,MaxRSS,MaxRSSNode,ReqMem,State,ExitCode
seff <JOBID>
```

- `MaxRSS` é por tarefa (ou por passo, conforme versão) — confirme a semântica local.
- `--mem` é por nó; `--mem-per-cpu` multiplica pelas CPUs.
- Deixe folga (tipicamente 15–30%) para picos, cache e fragmentação. Justifique o valor.
- Memória insuficiente gera `OUT_OF_MEMORY` (cgroup), não necessariamente erro da aplicação.

## 3. Tempo

1. Meça uma execução menor: `T(n)` para `n` reduzido.
2. Estime o expoente de escala a partir de dois pontos: `p = log(T2/T1)/log(n2/n1)`.
3. Extrapole para o tamanho alvo e **declare o expoente assumido**.
4. Some: inicialização, leitura/escrita de dados, compilação (se houver), pós-processamento.
5. Aplique margem (tipicamente 20–50%) e arredonde para cima.

Nunca use `--time` no máximo da partição "por segurança": aumenta a fila e mascara
problemas. Walltime curto também pode causar `TIMEOUT` e perda de trabalho.

## 4. CPUs, tarefas e threads

| Modelo | Regra |
|---|---|
| serial | `--ntasks=1 --cpus-per-task=1` |
| OpenMP | `--ntasks=1 --cpus-per-task=N`; `OMP_NUM_THREADS=N` |
| MPI | `--ntasks=R`; `--cpus-per-task=1` salvo híbrido |
| híbrido | `R` ranks × `T` threads ≤ CPUs alocadas |
| GPU | CPUs suficientes para alimentar a GPU; medir, não adivinhar |

- `--ntasks` não é número de threads.
- SMT (2 threads/core) não dobra desempenho; não conte com isso sem medir.
- Oversubscription degrada e pode estourar memória por tarefa.

## 5. GPUs

- Dimensione pela memória da GPU e pelo tamanho do lote, não pelo número de GPUs.
- Meça com `nvidia-smi --query-gpu=memory.used,utilization.gpu --format=csv`.
- Uma GPU subutilizada indica gargalo de CPU, I/O ou kernel — mais GPUs não resolvem.
- Confirme arquitetura (`compute capability`) antes de fixar `-arch=sm_XX`.

## 6. Escalonamento

Eficiência paralela forte: `E(p) = T(1) / (p · T(p))`.

- `E` próximo de 1: bom uso dos recursos.
- `E` caindo com `p`: overhead de comunicação ou serialização.
- Speedup negativo ou nulo: não aumente recursos; investigue o gargalo.

Para comparação justa, use o mesmo tamanho de problema (escala forte) ou problema por
processo constante (escala fraca); declare qual.

## 7. Ciclo de refinamento

```text
estimativa (hipótese)
   → execução piloto autorizada
      → medição (Elapsed, MaxRSS, TotalCPU, utilização de GPU)
         → ajuste com justificativa
            → nova execução, preservando a configuração anterior
```

Preserve a configuração anterior em `DECISIONS.md` para comparação. Não altere um job
"VALIDADO" sem apresentar diff e receber aprovação.

## 8. Tabela para o manifesto

| Recurso | Previsto | Medido | Fonte da medição | Ajuste proposto |
|---|---|---|---|---|
| tempo | | | `sacct Elapsed` | |
| memória | | | `sacct MaxRSS` | |
| CPUs | | | `seff` | |
| GPUs | | | `nvidia-smi` | |

Valores previstos e medidos nunca se misturam. Medição ausente = coluna vazia, não
estimativa disfarçada.
