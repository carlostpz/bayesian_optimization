# HANDOFF — skills-agents

> Última atualização: **2026-12-15**
> Estado geral: equipe de 8 agentes de HPC em `.github/agents/` criada conforme `docs/memorial-equipe-agentes-hpc.md`, com `AGENTS.md` novo, `README.md` atualizado e symlink de `slurm-job-assistant` restaurado em `.github/skills/`. Alterações ainda **não commitadas**.
> Sessão/agente: GitHub Copilot · Nó de trabalho: `mgt1`

## 1. Identificação

- Repositório: `skills-agents` — https://github.com/wvianna/skills-agents
- Diretório local: `/home/william.vianna/spack/env-skill`
- Branch: `master` (HEAD `7945403`, 1 commit à frente de `origin/master`)
- Responsável: William da Silva Vianna

## 2. Objetivo do usuário

Manter uma coleção de skills de agentes (Copilot/Claude Code) organizada, documentada e licenciada.

## 3. Requisitos originais

| ID | Requisito | Status |
|---|---|---|
| R-001 | Criar `.gitignore` adequado ao conteúdo do repo | CONCLUÍDO |
| R-002 | Criar `README.md` descrevendo estrutura e skills | CONCLUÍDO |
| R-003 | Definir licença MIT | CONCLUÍDO |
| R-004 | Documentar a diferença entre `.github/` e `.agents/` | CONCLUÍDO (no README) |
| R-005 | Proibir agentes de inventar requisito/dado; perguntar ao usuário se o pedido for inconsistente ou incompleto | CONCLUÍDO (seção "Não inventar: perguntar" em `copilot-instructions.md` + regra em cada agente) |
| R-006 | Instalar no repo a skill `firecrawl/anydoc` (`convert-documents-to-markdown`) com instruções de instalação dos conversores | CONCLUÍDO — `SKILL.md` local já era idêntico ao upstream (verificado por `diff`) + linha local de ponteiro; novo symlink em `.github/skills/` e `INSTALL.md` local com as vias npx/npm/PyPI/cargo e fallback `pandoc`/`libreoffice` |
| R-007 | Criar a equipe de agentes HPC conforme `docs/memorial-equipe-agentes-hpc.md` (8 perfis, gates, leitura seletiva, `AGENTS.md`) | CONCLUÍDO — 8 perfis em `.github/agents/`, `AGENTS.md` criado, `README.md` atualizado, symlink `slurm-job-assistant` restaurado |

## 4. Estrutura do repositório

```
.github/skills/   # 4 skills + symlink slurm-job-assistant
                  #   sdd-software, artigo-cientifico-latex,
                  #   monografia-engenharia-latex, ai-prompt-engineering-safety-review,
                  #   convert-documents-to-markdown (symlink), slurm-job-assistant (symlink)
.agents/skills/   # 3 skills: spack-hpc-environment, convert-documents-to-markdown,
                  #             slurm-job-assistant
.github/agents/   # 8 perfis: 00 orquestrador, 10 planejador SDD, 20 Spack, 30 Slurm,
                  #             40 desenvolvedor, 50 testes/validacao, 60 documentador,
                  #             70 revisor/seguranca
.github/copilot-instructions.md   # regras comuns dos agentes
AGENTS.md         # catálogo dos perfis e regras de delegação
HANDOFF.md        # estado e continuidade entre sessões
docs/             # memoriais de criação e relatório de implementação
images/           # QR code usado no README
```

Formato: cada skill é uma pasta com `SKILL.md` (frontmatter `name` + `description`) e, opcionalmente, `references/`, `rules/`, `templates/`, `workflows/`, `scripts/`, `profiles/`.

## 5. Arquivos criados/alterados nesta sessão

| Arquivo | Papel |
|---|---|
| `.github/agents/00-orquestrador-hpc.agent.md` | orquestra etapas, delega subagentes, controla gates e grava `HANDOFF.md` |
| `.github/agents/10-planejador-sdd.agent.md` | requisitos, escopo e critérios via `sdd-software` |
| `.github/agents/20-especialista-spack.agent.md` | ambiente Spack reprodutível via `spack-hpc-environment` |
| `.github/agents/30-especialista-slurm.agent.md` | recursos e `sbatch` via `slurm-job-assistant` |
| `.github/agents/40-desenvolvedor.agent.md` | implementação do escopo aprovado |
| `.github/agents/50-testes-validacao.agent.md` | testes e evidências local/simulado/cluster |
| `.github/agents/60-documentador-tecnico.agent.md` | README e documentação técnica |
| `.github/agents/70-revisor-seguranca.agent.md` | revisão somente leitura via `git diff` |
| `AGENTS.md` | catálogo dos 8 perfis, delegação, gates e regras de contexto |
| `README.md` | estrutura, tabela de perfis, fluxo Mermaid e documentação atualizados |
| `.github/skills/slurm-job-assistant` | symlink restaurado para `.agents/skills/slurm-job-assistant` |

Arquivos deletados no working tree pelo usuário (não recriados): os 5 perfis antigos
(`00-coordenador-hpc`, `10-implementador-software`, `40-revisor-hpc` etc.) e
`docs/memorial-criacao-agentes.md`.

## 6. Pendências

| ID | Pendência | Observação |
|---|---|---|
| P-001 | Commitar `README.md`, `HANDOFF.md`, `copilot-instructions.md`, os 5 agentes, o symlink de `convert-documents-to-markdown` e o `INSTALL.md` | CONCLUÍDO nos commits `74f7c8e` e `b75a402` |
| P-002 | Enviar o commit (`git push`) | CONCLUÍDO — `master` e `origin/master` em `b75a402` |
| P-003 | Adicionar cabeçalho de licença nos `SKILL.md` | opcional, não solicitado |
| P-004 | Definir licença dos templates de terceiros, se houver | não verificada a origem de cada skill |
| P-005 | Executar os 11 cenários de `tests/scenarios/` | comportamento agêntico; nenhum executado |
| P-006 | Preencher perfil real em `profiles/` | depende de descoberta read-only autorizada |
| P-007 | Validar `sbatch --test-only` com autorização | Gate A5 |
| P-008 | Confirmar os 8 agentes no seletor do VS Code | `.github/agents/*.agent.md`; validar frontmatter com `yaml.safe_load` |
| P-009 | Registrar a arquitetura dos agentes em `agents.md` | CONCLUÍDO em `AGENTS.md` (catálogo) e no README |
| P-010 | Commitar a nova equipe (`AGENTS.md`, 8 agentes, `README.md`, `HANDOFF.md`, symlink) | aguarda pedido explícito do usuário |

## 7. Notas para quem continuar

- Não existe `package.json`, Makefile ou CI — é repositório de conteúdo (Markdown + scripts shell), sem build.
- Os scripts em `.agents/skills/spack-hpc-environment/scripts/` não foram executados/validados nesta sessão.
- A divisão `.github/` vs `.agents/` é apenas de **onde o cliente procura**: mesma skill precisa ser duplicada ou linkada para ser visível nos dois.
- `slurm-job-assistant` é canônica em `.agents/skills/` e exposta por symlink em `.github/skills/`.
- Tutorial de referência clonado em `~/spack/tutorial-slurm-benchmarks-cpuXgpu` (fora do repo); o `AGENTS.md` dele trata de ESP8266, não do tutorial Slurm.
- Os testes da skill usam `mktemp` e não escrevem no repositório.
- Idioma do repositório: português (pt-BR).
- Agentes: `.github/agents/` (00 orquestrador, 10 planejador SDD, 20 Spack, 30 Slurm, 40 desenvolvedor, 50 testes/validação, 60 documentador, 70 revisor/segurança). O gestor de gates está incorporado ao `00-orquestrador-hpc`.
- Regras comuns dos agentes: `.github/copilot-instructions.md`; catálogo e delegação: `AGENTS.md`; não duplicar nos perfis.
- Arquitetura e diagramas dos agentes: README, seção "Agentes de IA para HPC".
- `convert-documents-to-markdown`: `SKILL.md` é o upstream `firecrawl/anydoc` **mais uma linha local** apontando `INSTALL.md` (re-aplicar após resync com o upstream); `INSTALL.md` é local (instruções de conversor). Exposição ao Copilot por symlink, igual a `slurm-job-assistant`. Nenhum conversor foi instalado nem executado nesta sessão; a máquina já tem Node v26, `pandoc` e `libreoffice`.

## 8. Verificação rápida do estado

```bash
git status --short
git log --oneline -3
ls -l .github/skills
```
