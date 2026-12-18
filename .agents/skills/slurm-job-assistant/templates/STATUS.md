# STATUS — <slug>

> Última atualização: **<AAAA-MM-DD HH:MM>**
> Etapa atual: **<F0–F7 e nome>**
> Estado geral: **<RASCUNHO / VALIDADO / EXECUTADO>**

## 1. Identificação

- Projeto: <nome>
- Diretório: `jobs/<slug>/`
- Responsável: <usuário>
- Regras permanentes: <`AGENTS.md` ou equivalente>

## 2. Objetivo

<Uma frase verificável.>

## 3. Requisitos levantados

| ID | Requisito | Tipo | Status | Origem |
|---|---|---|---|---|
| R-001 | <...> | funcional | <CONFIRMADO/HIPOTESE/DESCONHECIDO> | <usuário> |

## 4. Configuração atual

| Diretiva | Valor | Base |
|---|---|---|
| `--partition` | <...> | <perfil/data> |
| `--nodes` | <...> | |
| `--ntasks` | <...> | |
| `--cpus-per-task` | <...> | |
| `--mem` | <...> | |
| `--time` | <...> | |
| GPU | <...> | |

## 5. Arquivos

| Arquivo | Estado | Observação |
|---|---|---|
| `sbatch.slurm` | <rascunho/validado> | |
| `README.md` | | |
| `DECISIONS.md` | | |
| `HANDOFF.md` | | |
| `execution-manifest.md` | | |

## 6. Testes realizados

| ID | Teste | Data | Resultado | Evidência |
|---|---|---|---|---|
| T-001 | `bash -n` | | <APROVADO/REPROVADO> | |

## 7. Pendências

| ID | Pendência | Depende de | Prioridade |
|---|---|---|---|
| P-001 | <...> | <usuário/servidor> | <alta/média/baixa> |

## 8. Riscos

| ID | Risco | Impacto | Mitigação |
|---|---|---|---|
| R-001 | <...> | <...> | <...> |

## 9. Hipóteses em aberto

- <valor estimado> — validar em execução piloto.

## 10. Próxima ação recomendada

1. <ação concreta e verificável>

> Não use percentuais de progresso sem critério objetivo. "3 de 5 gates aprovados" é
> aceitável; "70% pronto" não é.
