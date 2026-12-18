# Protocolo de handoff entre agentes

Referência da fase F7. Um handoff ruim custa mais que refazer o trabalho.

## 1. Quando atualizar

- Antes de encerrar uma sessão de trabalho.
- Antes de interromper uma etapa longa (instalação, fila de jobs).
- Ao receber resultado novo que muda o estado do projeto.
- Ao registrar desvio ou bloqueio.

## 2. Conteúdo mínimo do `HANDOFF.md`

1. Identificação do projeto.
2. Objetivo do usuário (em uma frase verificável).
3. Requisitos originais (funcionais e não funcionais).
4. Arquitetura da infraestrutura relevante.
5. Inventário realizado (link para `CLUSTER-INVENTORY.md`).
6. Estado do Spack (versão, raiz, árvore de instalação).
7. Especificações do ambiente (`spack.yaml`).
8. Pacotes solicitados.
9. Pacotes instalados.
10. Pacotes externos reutilizados.
11. Versões e dependências relevantes.
12. Arquivos criados.
13. Arquivos modificados.
14. Comandos executados (os que mudaram estado).
15. Aprovações recebidas (gate, data, decisão).
16. Testes realizados.
17. Resultados.
18. Problemas encontrados.
19. Soluções adotadas.
20. Pendências.
21. Restrições ativas.
22. Próximas ações recomendadas.

Use `../templates/HANDOFF.md`. Itens sem informação recebem `não aplicável` ou
`não verificado` — nunca são omitidos.

## 3. Classificação de status

| Status | Definição |
|---|---|
| `CONCLUÍDO` | executado **e** validado com evidência |
| `EXECUTADO_NÃO_VALIDADO` | executado, sem validação conclusiva |
| `PLANEJADO` | proposto, não executado |
| `BLOQUEADO` | depende de autorização, hardware ou terceiro |
| `PENDENTE` | aguardando continuidade, sem impedimento conhecido |

"Não testei mas deve funcionar" → `EXECUTADO_NÃO_VALIDADO`.
"Não testei porque o nó estava ocupado" → `BLOQUEADO` com causa.

## 4. Regras de escrita

- Estado verificado, não intenção. "Pretendo rodar N=4096" não é estado.
- Diferenciar fato observado de inferência (mesma disciplina da fase F3).
- Registrar o **porquê** das decisões, não só o quê (o próximo agente não estava lá).
- Citar caminhos relativos ao projeto e IDs de job reais.
- Não colar saídas enormes: link para `reports/` e resuma o essencial.
- Desvios: `SPEC_DEVIATION-NNN` com causa, impacto e resolução.
- Decisões arquiteturais: `ADR-NNN` (contexto, decisão, alternativas, consequência).
- Rastreabilidade: `FR-###`/`NFR-###`/`CA-###`/`T-###` quando o projeto usa SDD.

## 5. Desvios

```markdown
| ID | Descrição | Causa | Impacto | Resolução |
|---|---|---|---|---|
| SPEC_DEVIATION-001 | docs apontavam CUDA 12.4.0 em /usr/local | suposição antiga | build falharia | alinhado ao externo 12.4.1 real |
```

Desvio sem causa e impacto é inútil. Desvio escondido é pior.

## 6. Regra para quem retoma

Antes de agir, o próximo agente deve:

1. Ler `HANDOFF.md` e as regras do projeto.
2. **Verificar o estado real** dos itens dinâmicos (fila, arquivos, ambiente, lock).
3. Tratar divergência entre documento e realidade como sinal: atualize o handoff após
   confirmar.
4. Não presuma que uma aprovação anterior continua válida para uma operação nova.
5. Não repita etapas concluídas sem motivo; não pule validações pendentes.

Comando típico de retomada:

```bash
squeue -u "$USER"
spack -e ./hpc-ia find
ls reports/ | tail
```

## 7. Handoff em interrupção abrupta

Se a sessão for interrompida durante operação longa:

- registre o comando em execução e o que ele pode ter alterado;
- marque o item como `EXECUTADO_NÃO_VALIDADO` (não como concluído);
- indique como verificar o resultado (`spack find`, `ls`, `sacct`);
- não apague lock/manifesto para "limpar".

## 8. Critério de bom handoff

Outro agente, sem acesso à conversa, consegue:

- explicar por que cada pacote está no ambiente;
- reproduzir o build;
- saber o que falta e o que bloqueia;
- continuar sem refazer inventário já registrado;
- distinguir o que é fato do que é hipótese.
