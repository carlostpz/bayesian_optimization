# Manifesto de execução — <slug>

> Regra: **previsto** e **medido** são colunas diferentes. Campo sem medição fica
> `NÃO MEDIDO`; nunca copie o previsto para a coluna de medição.

## 1. Identificação da execução

| Campo | Valor |
|---|---|
| JobID | <...> |
| Nome do job | <...> |
| Usuário | <...> |
| Data/hora de início | <AAAA-MM-DD HH:MM:SS> |
| Data/hora de fim | <...> |
| Partição | <...> |
| Nó(s) | <...> |
| Estado final | <COMPLETED/FAILED/TIMEOUT/...> |
| ExitCode | <...> |

## 2. Código

| Campo | Valor |
|---|---|
| Repositório | <url> |
| Commit | `<hash>` |
| `git status` | <limpo/modificado: ...> |
| Versão/tag da aplicação | <...> |
| Comando de compilação | `<...>` |

## 3. Ambiente

| Componente | Versão | Origem |
|---|---|---|
| Compilador | <...> | `module list` |
| MPI | <...> | |
| CUDA / driver | <...> / <...> | `nvcc --version`, `nvidia-smi` |
| Python | <...> | `python -V` |
| Pacotes Python | <ver `pip freeze`> | `pip freeze` |
| Módulos carregados | <...> | `module list` |
| Spack (se usado) | <...> | `spack --version`, `spack.lock` |

## 4. Hardware

| Recurso | Valor | Fonte |
|---|---|---|
| CPU | <modelo> | `lscpu` |
| Sockets / cores / threads | <...> | `lscpu` |
| Memória por nó | <...> | `scontrol show node` |
| GPU | <modelo, UUID, driver, CC> | `nvidia-smi -q` |
| Nós alocados | <...> | `scontrol show job` |

## 5. Configuração Slurm

| Diretiva | Previsto | Efetivo |
|---|---|---|
| Nós | | |
| Tarefas | | |
| CPUs/tarefa | | |
| Memória | | |
| Tempo | | |
| GRES | | |

## 6. Parâmetros da aplicação

| Parâmetro | Valor |
|---|---|
| <...> | <...> |
| Entrada | `<arquivo>` (sha256: `<...>`) |

## 7. Resultados e recursos

| Métrica | Previsto | Medido | Fonte |
|---|---|---|---|
| Tempo total (`Elapsed`) | | | `sacct` |
| Memória máxima (`MaxRSS`) | | | `sacct`/`seff` |
| CPUs alocadas | | | `sacct AllocCPUS` |
| Utilização de GPU | | | `nvidia-smi` |
| Estado | — | | `sacct` |

## 8. Artefatos

| Artefato | Caminho | Tamanho | Checksum |
|---|---|---|---|
| stdout | `logs/...` | | |
| stderr | `logs/...` | | |
| resultado | `results/...` | | |

## 9. Condições experimentais

- Nó exclusivo? <sim/não>
- Warmup: <...>
- Repetições: <...>
- Seed: <...>
- Precisão numérica: <...>
- Limitações: <...>

## 10. Conclusão

<O que a execução demonstrou. Não extrapole além das condições medidas.>
