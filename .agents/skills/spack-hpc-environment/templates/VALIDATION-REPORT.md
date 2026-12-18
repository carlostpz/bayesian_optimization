# VALIDATION-REPORT — <projeto / ambiente>

> Data: <AAAA-MM-DD> · Nó: <hostname> · Sessão/agente: <id>
> Ambiente: `<env>` · Lock: <hash/data> · Spack: <versão>
> Escopo do relatório: <o que foi validado e o que ficou fora>

## 1. Resumo

| Status | Quantidade |
|---|---|
| APROVADO | <n> |
| REPROVADO | <n> |
| INCONCLUSIVO | <n> |
| NÃO EXECUTADO | <n> |
| PENDENTE | <n> |

Conclusão em uma frase: <...>

## 2. Testes

| ID | Objetivo | Comando | Data/hora | Nó/job | Exit | Evidência | Status |
|---|---|---|---|---|---|---|---|
| T-001 | <ambiente ativa> | `spack env activate ./<env>` | <...> | <host> | 0 | <log/arquivo> | APROVADO |
| T-002 | <BLAS linka e calcula> | `validate-environment.sh` | <...> | <host> | 0 | <log> | APROVADO |
| T-003 | <CUDA enxerga dispositivo> | `<srun ...>` | <...> | <jobid> | — | — | PENDENTE |

Regra: sem evidência anexada, o status não pode ser `APROVADO`.

## 3. Detalhamento

### T-001 — <objetivo>

- Ambiente: `<comando de ativação>`
- Comando exato:

```bash
<comando>
```

- Saída relevante:

```text
<trecho>
```

- Critério: <objetivo e tolerância>
- Status: <APROVADO/...>
- Observações: <...>

## 4. Validação numérica

| Item | Valor |
|---|---|
| Referência | <CPU / analítico> |
| Métrica de erro | <max abs / norma relativa> |
| Tolerância declarada | <...> |
| Erro medido | <...> |
| Status | <...> |

## 5. Validação de desempenho (se aplicável)

| Configuração | N | Reps | Métrica | Valor | Condição do nó |
|---|---|---|---|---|---|
| <CPU/1 GPU/2 GPUs> | <...> | <...> | <kernel/end-to-end> | <...> | <exclusivo/compartilhado> |

- Metadados: `reports/metadata-*.txt`
- Limitações: <...>

## 6. Significado dos status

| Status | Significado |
|---|---|
| APROVADO | executado, critério atingido, evidência disponível |
| REPROVADO | executado, critério não atingido (saída de erro anexada) |
| INCONCLUSIVO | executado em condição que impede julgamento |
| NÃO EXECUTADO | planejado e não executado, com justificativa |
| PENDENTE | bloqueado por hardware/autorização; **nunca** equivale a aprovação |

## 7. Pendências de validação

| ID | O que falta | Bloqueio | Como desbloquear |
|---|---|---|---|
| PEND-001 | <...> | <hardware/autorização> | <...> |

## 8. Limitações

- <ex.: nó compartilhado durante a medição>
- <ex.: teste MPI não executado por política do nó de login>
- <ex.: GPU validada apenas em 1 dispositivo>
