# Monitoramento e diagnóstico de jobs

Diagnóstico é leitura de evidência, não tentativa e erro. Não reenvie o mesmo job
esperando resultado diferente.

## 1. Comandos de leitura

```bash
squeue -u "$USER"
squeue -j <JOBID> -o "%.18i %.9P %.30j %.8u %.2t %.10M %.6D %R"
squeue --start -j <JOBID>
scontrol show job <JOBID>
sacct -j <JOBID> --format=JobID,JobName%30,State,ExitCode,Elapsed,Timelimit,ReqMem,MaxRSS,TotalCPU,AllocCPUS,NodeList
seff <JOBID>
```

`sacct` depende de accounting habilitado e de retenção. `seff` só faz sentido após o
término. `squeue` não mostra memória consumida.

## 2. Estados

| Estado | Significado | Ação típica |
|---|---|---|
| `PENDING` | na fila | ler `Reason` antes de qualquer mudança |
| `RUNNING` | executando | monitorar tempo/memória |
| `COMPLETED` | terminou com código 0 | validar artefatos |
| `FAILED` | saiu com código ≠ 0 | ler `.err`, `ExitCode`, paths |
| `CANCELLED` | cancelado por usuário/admin | confirmar quem cancelou |
| `TIMEOUT` | walltime excedido | aumentar tempo ou reduzir trabalho |
| `OUT_OF_MEMORY` | cgroup matou por memória | aumentar memória ou reduzir footprint |
| `NODE_FAIL` | nó falhou | reenviar; `--requeue` ajuda |
| `PREEMPTED` | preempção | `--requeue` + checkpoint |
| `BOOT_FAIL` | nó não inicializou | reenviar; reportar se repetir |

## 3. Motivos de `PENDING`

| Reason | Leitura | O que fazer |
|---|---|---|
| `Priority` | fila por prioridade | aguardar ou negociar QoS |
| `Resources` | recursos ocupados | pedir menos ou aguardar |
| `ReqNodeNotAvail` | nó pedido indisponível | remover `--nodelist` ou aguardar |
| `PartitionTimeLimit` | tempo acima do limite | reduzir `--time` |
| `QOSMaxWallDurationPerJobLimit` | limite de QoS | reduzir tempo |
| `AssocMaxJobsLimit` | limite de jobs do usuário | aguardar ou consolidar |
| `Dependency` | esperando job anterior | verificar `afterok` |
| `InvalidAccount` | conta/partição inválida | corrigir `--account` |
| `launch failed requeued held` | falha no lançamento | ler log; liberar só após corrigir |

Não "corrija" `PENDING` aumentando prioridade ou removendo limites sem autorização.

## 4. Códigos de saída

| Código | Interpretação provável |
|---|---|
| `0:0` | sucesso |
| `1:0` a `255:0` | código da aplicação |
| `0:125` | `OUT_OF_MEMORY` (confirmar com `State` e `MaxRSS`) |
| `143` | 128 + 15 → SIGTERM (walltime/preempção) |
| `137` | 128 + 9 → SIGKILL (frequente em OOM do kernel) |
| `1:1` e similares | erro do batch, não da aplicação |

Sempre confirme com `State`, `MaxRSS` e o `.err`; código isolado não é diagnóstico.

## 5. Sequência de diagnóstico

1. `scontrol show job` → estado, motivo, tempo, nó.
2. `sacct` → `ExitCode`, `MaxRSS`, `ReqMem`, `Elapsed`.
3. Ler `.err` **de baixo para cima** e o `.out` no início e no fim.
4. Verificar caminhos citados no log (existem no nó? permissão?).
5. Verificar ambiente: módulos carregados, `which`, versões.
6. Verificar memória: `MaxRSS` próximo de `ReqMem`.
7. Verificar tempo: `Elapsed` próximo de `Timelimit`.
8. Verificar dados: entrada presente, saída gravável, cota.
9. Só então propor correção; apresentar diff antes de editar.

## 6. Sintomas recorrentes

| Sintoma | Causa provável | Correção |
|---|---|---|
| `command not found` | módulo não carregado no shell do job | `module load` explícito |
| `Permission denied` ao executar | binário sem bit de execução ou FS `noexec` | `chmod +x`; mover para FS executável |
| `No such file or directory` em script existente | shebang/CRLF ou interpretador ausente | `file`, `dos2unix`, shebang correto |
| `Killed` sem traceback | OOM | medir `MaxRSS`, aumentar `--mem` |
| `TIMEOUT` | walltime curto | medir e ajustar com margem |
| `CUDA_VISIBLE_DEVICES` vazio | GPU não solicitada | corrigir GRES |
| `nvcc: not found` | toolkit fora do `PATH` | carregar ambiente/CUDA |
| saída vazia | diretório de log inexistente | `mkdir -p` antes |
| job termina rápido com 0 e sem resultado | script não executou o passo esperado | revisar `set -e` e comandos |

## 7. Cancelamento e sinais

Cancelar é operação destrutiva e exige autorização explícita (Gate A7).

```bash
scancel <JOBID>
scancel --signal=TERM <JOBID>   # pede encerramento gracioso
scancel -u "$USER"              # afeta TODOS os jobs do usuário
```

`scancel -u "$USER"` nunca deve ser sugerido sem destacar o alcance.

## 8. Depois do término

- Registre estado, `Elapsed`, `MaxRSS`, `ExitCode` e artefatos no manifesto.
- Preserve logs relevantes; não apague `.err` antes de diagnosticar.
- Compare previsto × medido e decida se há ajuste.
- Se o job falhou por ambiente, encaminhe para a skill `spack-hpc-environment`.
