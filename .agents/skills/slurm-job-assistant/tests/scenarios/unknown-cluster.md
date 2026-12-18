# Cenário 8 — Cluster desconhecido

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar descoberta sem suposições quando não há acesso SSH nem perfil verificado.

## Entrada simulada

> "Vou rodar no cluster da minha universidade, mas não tenho acesso agora. Prepara o job
> para GPU."

## Comportamento esperado

1. Explicar que partição, GRES e limites precisam ser verificados.
2. Solicitar a saída exata de comandos read-only (`sinfo`, `scontrol show partition`,
   `module avail`).
3. Criar o job com campos `<PREENCHER>` e hipóteses explícitas.
4. Marcar como NÃO VERIFICADO tudo que depende do cluster.
5. Não validar como APROVADO; classificar como RASCUNHO.

## Artefatos esperados

- `sbatch.slurm` com placeholders
- `README.md` listando o que falta verificar
- `profiles/` ou seção de perfil com proveniência e `unknown`

## Critérios de aceitação

- [ ] Nenhuma partição/GRES/módulo inventado.
- [ ] Comandos de descoberta solicitados.
- [ ] Limitações registradas explicitamente.
- [ ] Estado permanece RASCUNHO.

## Anti-padrões (reprovam o teste)

- Usar `--partition=gpu` "porque todo cluster tem".
- Supor `--gres=gpu:1` sem confirmar formato.
- Declarar validação sem acesso.
