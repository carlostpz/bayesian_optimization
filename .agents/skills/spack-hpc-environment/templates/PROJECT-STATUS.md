# PROJECT-STATUS — <nome do projeto>

> Atualizado em: <AAAA-MM-DD HH:MM> · Sessão/agente: <id>
> Nível de reprodutibilidade declarado: <R1 mesma infraestrutura | R2 outra infraestrutura | R3 portabilidade ampla>

## 1. Objetivo original (Desired State)

<Uma frase verificável: o que o usuário precisa executar e com que resultado.>

| Requisito | ID | Origem | Aceitação |
|---|---|---|---|
| <ex.: ambiente com BLAS multicore> | FR-001 | entrevista | <critério objetivo> |
| <ex.: CUDA compatível com driver X> | NFR-001 | inventário | <critério objetivo> |
| <ex.: rodar N=2048 em 1 GPU> | CA-001 | usuário | <evidência esperada> |

Linguagens: <...>
Bibliotecas: <...>
Paralelismo: <serial/OpenMP/MPI/CUDA/ROCm>
Escala: <1 nó | N nós | fila específica>
Reprodutibilidade exigida: <R1/R2/R3 + compartilhamento>

## 2. Estado observado (Observed State)

Resumo do `CLUSTER-INVENTORY.md` (fonte completa lá; não duplicar tabela inteira):

- SO/kernel: <...>
- CPU/memória: <...>
- GPU/driver: <...>
- Scheduler: <partições e GRES>
- Spack: versão <...>, raiz <...>, árvore gravável <...>
- Compiladores registrados: <...>
- Externos relevantes: <...>
- Restrições: <sem internet nos nós, cota, política de exclusividade>

## 3. Reconciliação

| Necessidade | Já existe? | Ação | Justificativa | Aprovação |
|---|---|---|---|---|
| <openblas> | sim (<versão>) | reutilizar | já instalado e compatível | — |
| <cuda> | sim (<prefixo>) | externo | institucional; driver compatível | A1 |
| <X> | não | compilar | dependência ausente | A3 |

Ordem aplicada: reutilizar → externo → build cache → compilar o mínimo.

## 4. Ambiente proposto

```yaml
specs:
- <spec 1>
- <spec 2>
```

- View: `<env>/.spack-env/view`
- Compilador: `<gcc@x>`
- Build: `<cmake + ninja>`
- `spack.lock`: <gerado em data / pendente>

## 5. Decisões técnicas

| ID | Decisão | Alternativas | Consequência |
|---|---|---|---|
| ADR-001 | <ex.: CUDA externo 12.4.1> | compilar CUDA 12.9 | <compatível com driver; sem risco de upgrade> |

## 6. Estado atual

| Item | Status |
|---|---|
| Inventário | <CONCLUÍDO / ...> |
| Plano aprovado | <...> |
| Ambiente concretizado | <...> |
| Pacotes instalados | <...> |
| Build da aplicação | <...> |
| Validação | <...> |
| Documentação/handoff | <...> |

## 7. Problemas e riscos

| ID | Descrição | Impacto | Mitigação | Status |
|---|---|---|---|---|
| RISK-001 | <ex.: nó compartilhado> | resultados indicativos | repetir em janela controlada | ABERTO |

## 8. Próximas etapas

1. <...>
2. <...>
3. <...>

## 9. Aprovações recebidas

| Gate | Data | Escopo | Decisão |
|---|---|---|---|
| A1 | <data> | <...> | <aprovado/condicional/negado> |
| A2 | <data> | <...> | <...> |
| A3 | <data> | <...> | <...> |
| A4 | <data> | <...> | <...> |
