# Histórico de decisões — <slug>

> Formato fixo. Decisão proposta não é decisão aprovada.
> Status possíveis: **Proposta** · **Aprovada** · **Rejeitada** · **Substituída**.

## DEC-001 — <título curto>

**Data:** <AAAA-MM-DD>

**Contexto:**
<Qual problema ou escolha motivou a decisão. Fatos, não opinião.>

**Decisão:**
<O que foi decidido, em uma frase verificável.>

**Justificativa:**
<Por que esta opção, com base em qual evidência.>

**Alternativas avaliadas:**
| Alternativa | Motivo de descarte |
|---|---|
| <...> | <...> |

**Impactos:**
<Consequências técnicas, de custo, de tempo e de reprodutibilidade.>

**Aprovação:**
<Usuário ou responsável, com data.>

**Status:** Proposta

---

## Modelo para novas decisões

```markdown
## DEC-00N — <título>

**Data:** AAAA-MM-DD

**Contexto:**
...

**Decisão:**
...

**Justificativa:**
...

**Alternativas avaliadas:**
...

**Impactos:**
...

**Aprovação:**
...

**Status:** Proposta | Aprovada | Rejeitada | Substituída
```

## Decisões típicas deste domínio

| Tema | Exemplo |
|---|---|
| Partição | CPU × GPU × fila com limite maior |
| Modelo de paralelismo | OpenMP × MPI × híbrido |
| Recursos | memória/tempo iniciais e refinamento após piloto |
| Ambiente | módulos × Spack × container |
| Compilação | login node × job |
| Dados | scratch × projeto; retenção |
| Array | tamanho, concorrência, reenvio parcial |
| Checkpoint | suportado × divisão em blocos |
| Submissão | autorização e escopo do Gate A6 |
