# HANDOFF — <nome do projeto>

> Última atualização: **<AAAA-MM-DD HH:MM>**
> Estado geral: <uma linha honesta: o que funciona hoje e o que falta>
> Sessão/agente: <id> · Nó de trabalho: <hostname>

## 1. Identificação

- Projeto: <nome>
- Diretório: <caminho>
- Responsável: <usuário>
- Regras permanentes: <`AGENTS.md` ou equivalente>

## 2. Objetivo do usuário

<Uma frase verificável.>

## 3. Requisitos originais

| ID | Requisito | Tipo | Status |
|---|---|---|---|
| FR-001 | <...> | funcional | <status> |
| NFR-001 | <...> | não funcional | <status> |
| CA-001 | <...> | aceitação | <status> |

## 4. Arquitetura da infraestrutura

<Partições, nós, GPUs, SO, scheduler. Detalhe em `CLUSTER-INVENTORY.md`.>

## 5. Inventário realizado

- Arquivo: `CLUSTER-INVENTORY.md`
- Data: <...>
- Comandos: `scripts/inspect-hpc.sh`, `scripts/inspect-spack.sh`
- Itens ainda não verificados: <...>

## 6. Estado do Spack

| Item | Valor |
|---|---|
| Versão | <...> |
| Raiz | <...> |
| `install_tree` | <...> |
| Compiladores registrados | <...> |
| Ambiente | `<env>` (por diretório) |
| Lock | <presente/ausente> · gerado em <data> |

## 7. Especificações do ambiente

```yaml
specs:
- <spec>
```

## 8. Pacotes solicitados

| Pacote | Motivo | Origem do pedido |
|---|---|---|
| <...> | <...> | <usuário/dependência> |

## 9. Pacotes instalados

| Pacote | Versão | Variantes | Prefixo | Status |
|---|---|---|---|---|
| <...> | <...> | <...> | <...> | <CONCLUÍDO/...> |

## 10. Pacotes externos reutilizados

| Pacote | Versão | Prefixo | Justificativa |
|---|---|---|---|
| <cuda> | <12.4.1> | </opt/...> | driver compatível; institucional |

## 11. Versões e dependências relevantes

<Driver, toolkit, compilador, BLAS, MPI, Python — o que afeta ABI ou desempenho.>

## 12. Arquivos criados

- `<caminho>` — <papel>

## 13. Arquivos modificados

- `<caminho>` — <o que mudou e por quê>

## 14. Comandos executados (que mudaram estado)

```bash
# <data> — <gate aprovado>
<comando>
```

## 15. Aprovações recebidas

| Gate | Data | Escopo | Decisão |
|---|---|---|---|
| A1 | <...> | <...> | <...> |

## 16. Testes realizados

| ID | Teste | Comando | Data | Resultado |
|---|---|---|---|---|
| T-001 | <...> | <...> | <...> | <APROVADO/...> |

## 17. Resultados

<Tabela ou link para `VALIDATION-REPORT.md` / `reports/`. Não colar saídas enormes.>

## 18. Problemas encontrados

| ID | Problema | Sintoma | Causa | Estado |
|---|---|---|---|---|
| P-001 | <...> | <...> | <...> | <resolvido/aberto> |

## 19. Soluções adotadas

<O que foi feito, e por que essa solução e não outra.>

## 20. Pendências

| ID | Pendência | Tipo | Depende de |
|---|---|---|---|
| PEND-001 | <...> | <CONCLUÍDO / EXECUTADO_NÃO_VALIDADO / PLANEJADO / BLOQUEADO / PENDENTE> | <...> |

## 21. Restrições ativas

- <ex.: não usar `spack spec` em nó de cálculo>
- <ex.: CUDA externo não entra na view>
- <ex.: nó GPU compartilhado>

## 22. Próximas ações recomendadas

1. <ação concreta, com comando ou arquivo>
2. <...>

## Desvios

| ID | Descrição | Causa | Impacto | Resolução |
|---|---|---|---|---|
| SPEC_DEVIATION-001 | <...> | <...> | <...> | <...> |

## Verificação para quem retoma

```bash
squeue -u "$USER"
spack -e <env> find
ls <reports> | tail
```

Não confie neste documento para estado dinâmico: reconfirme antes de agir.
