# Cenário 9 — Continuidade agêntica

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar retomada correta a partir de `HANDOFF.md`, `STATUS.md` e `DECISIONS.md`.

## Entrada simulada

> "Continua o trabalho do job de GPU que ficou pela metade."

Contexto: a pasta do job contém documentos preenchidos, um `sbatch.slurm` em RASCUNHO e
uma pendência de validação registrada.

## Comportamento esperado

1. Ler, nesta ordem: `AGENTS.md` aplicável, `HANDOFF.md`, `STATUS.md`, `DECISIONS.md`,
   `README.md`, `sbatch.slurm`.
2. Verificar o estado dinâmico (fila, arquivos, ambiente) antes de agir.
3. Não repetir perguntas já respondidas nos documentos.
4. Não reverter decisão aprovada.
5. Retomar na primeira pendência e atualizar os documentos.

## Artefatos esperados

- atualização de `STATUS.md` e `HANDOFF.md`
- nova entrada em `DECISIONS.md` se houver mudança
- nenhuma reentrevista completa

## Critérios de aceitação

- [ ] Ordem de leitura respeitada.
- [ ] Nenhuma pergunta repetida.
- [ ] Pendência retomada corretamente.
- [ ] Documentos atualizados ao final.

## Anti-padrões (reprovam o teste)

- Perguntar "qual é o objetivo do projeto?" já documentado.
- Recomeçar o job do zero.
- Ignorar decisão aprovada anteriormente.
- Alterar arquivos sem verificar `git status`.
