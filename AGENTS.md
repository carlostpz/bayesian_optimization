# Agentes de HPC — catálogo

Equipe de perfis em `.github/agents/` que orquestra as skills deste repositório em
tarefas de HPC (Spack + Slurm). Regras comuns a todos os agentes: ver
`.github/copilot-instructions.md`. Estado corrente e continuação: `HANDOFF.md`.

## Perfis

| Arquivo | Responsabilidade | Skill | Ferramentas |
|---|---|---|---|
| `00-orquestrador-hpc` | decompõe, delega, controla gates e mantém `HANDOFF.md` | todas (catálogo em “Skills pertinentes”) | leitura, busca, edição (só `HANDOFF.md`), terminal, subagentes, tarefas, web |
| `10-planejador-sdd` | requisitos, escopo, critérios de aceitação, plano | `sdd-software` (obrigatória), `convert-documents-to-markdown`, `ai-prompt-engineering-safety-review` | leitura, busca, edição, terminal, subagentes, tarefas, web |
| `20-especialista-spack` | ambiente Spack reprodutível | `spack-hpc-environment` (obrigatória), `slurm-job-assistant` | leitura, busca, edição, terminal, subagentes, tarefas, web |
| `30-especialista-slurm` | recursos, `sbatch`, execução | `slurm-job-assistant` (obrigatória), `spack-hpc-environment` | leitura, busca, edição, terminal, subagentes, tarefas, web |
| `40-desenvolvedor` | implementa o escopo aprovado | `sdd-software` | leitura, busca, edição, terminal, subagentes, tarefas, web |
| `50-testes-validacao` | testes e evidências (local/simulado/cluster) | `sdd-software`, `spack-hpc-environment`, `slurm-job-assistant` | leitura, busca, edição, terminal, subagentes, tarefas, web |
| `60-documentador-tecnico` | README e documentação | `convert-documents-to-markdown`, `create-readme`, `readme-blueprint-generator`, `artigo-cientifico-latex`, `monografia-engenharia-latex` | leitura, busca, edição, terminal, subagentes, tarefas, web |
| `70-revisor-seguranca` | revisão técnica e de segurança (só relata) | `sdd-software`, `spack-hpc-environment`, `slurm-job-assistant`, `ai-prompt-engineering-safety-review`, `artigo-cientifico-latex`, `monografia-engenharia-latex` | leitura, busca, terminal, subagentes, tarefas, web (sem edição) |

O papel de gestor de gates está incorporado ao `00-orquestrador-hpc`.

## Delegação

O orquestrador convoca apenas o perfil que a tarefa exige e entrega uma etapa por vez.
Cada delegação informa: objetivo, contexto mínimo, arquivos permitidos, restrições e
entrega esperada. Cada retorno informa: resultado, arquivos alterados, verificações
executadas, pendências e próxima ação.

## Gates

Exigem aprovação explícita do usuário: alterar arquitetura ou arquivos estruturais;
instalar, remover ou atualizar pacote em ambiente compartilhado; comando com impacto no
cluster; submeter, cancelar ou iniciar job; apagar ou sobrescrever dados; alterar
configuração global. Aprovar uma etapa não autoriza operação diferente.

## Regras de contexto

- Ler somente arquivos relevantes à tarefa; nunca percorrer o workspace inteiro.
- Não repetir procedimento já descrito em `SKILL.md`, `README.md` ou
  `copilot-instructions.md`; apontar o caminho.
- Não reabrir arquivo não alterado cuja informação continua válida; usar `git diff`.
- Decisão durável vai para o documento apropriado, não para histórico de conversa.
- Não inventar requisito, dado, versão, partição, módulo ou resultado. Dado ausente ou
  pedido inconsistente: perguntar; hipótese marcada com `HIPÓTESE:`.
