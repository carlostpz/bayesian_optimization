# HANDOFF — <slug>

> Última atualização: **<AAAA-MM-DD HH:MM>**
> Estado geral: <o que funciona hoje e o que falta, em uma frase honesta>
> Sessão/agente: <id> · Nó de trabalho: <hostname>

## 1. Identificação

- Projeto: <nome>
- Diretório: `jobs/<slug>/`
- Repositório e commit: <url> @ <hash>
- Responsável: <usuário>
- Regras permanentes: <`AGENTS.md` ou equivalente>

## 2. Objetivo original

<Uma frase verificável.>

## 3. Contexto técnico

| Item | Valor |
|---|---|
| Cluster | <nome> (perfil: `profiles/<slug>/`) |
| Partição | <...> |
| Scheduler | Slurm <versão verificada> |
| Modelo de execução | <cpu-single/openmp/mpi/gpu/array/...> |
| Ambiente | <módulos/Spack/venv> |
| Estado | <RASCUNHO/VALIDADO/EXECUTADO> |

## 4. Estado atual

<O que já foi feito e verificado. Cite JobID quando houver execução real.>

## 5. Decisões aprovadas

| ID | Decisão | Data | Gate |
|---|---|---|---|
| DEC-001 | <...> | | A2 |

## 6. Configuração atual do job

```bash
#SBATCH --job-name=<...>
#SBATCH --partition=<...>
#SBATCH --nodes=<...>
#SBATCH --ntasks=<...>
#SBATCH --cpus-per-task=<...>
#SBATCH --mem=<...>
#SBATCH --time=<...>
#SBATCH --gres=<...>
```

## 7. Arquivos existentes

| Arquivo | Estado | Observação |
|---|---|---|
| `sbatch.slurm` | | |
| `README.md` | | |
| `STATUS.md` | | |
| `DECISIONS.md` | | |
| `execution-manifest.md` | | |
| `.gitignore` | | |
| `logs/` | | |

## 8. Testes realizados

| ID | Teste | Comando | Data | Resultado |
|---|---|---|---|---|
| T-001 | <...> | <...> | | <APROVADO/REPROVADO/NÃO VERIFICADO> |

## 9. Resultados obtidos

<Tabela ou caminho para resultados/manifesto. Não colar saídas enormes.>

## 10. Problemas encontrados

| ID | Problema | Sintoma | Causa | Estado |
|---|---|---|---|---|
| P-001 | <...> | <...> | <...> | <aberto/resolvido> |

## 11. Hipóteses em aberto

- <...> — como validar.

## 12. Pendências

| ID | Pendência | Tipo | Depende de |
|---|---|---|---|
| P-001 | <...> | <bloqueado/pendente> | <...> |

## 13. Próximas ações

1. <ação concreta, verificável, na ordem>

## 14. Restrições ativas

- Não submeter sem Gate A6 explícito.
- Não alterar <arquivos/áreas> sem aprovação.
- <...>

---

# Instruções para o próximo agente

1. Leia o `AGENTS.md` aplicável.
2. Leia este `HANDOFF.md`.
3. Leia `STATUS.md`.
4. Leia `DECISIONS.md`.
5. Leia `README.md`.
6. Inspecione o `sbatch.slurm` existente.
7. Verifique o estado do Git antes de modificar arquivos.
8. Não repita perguntas já respondidas e documentadas.
9. Não descarte decisões anteriormente aprovadas.
10. Não execute submissões sem autorização explícita.
11. Retome a partir da primeira atividade pendente.
12. Atualize os documentos ao concluir cada etapa relevante.
