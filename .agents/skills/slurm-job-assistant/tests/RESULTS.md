# Resultados dos testes

> Execução: **2026-12-11** · Host: `mgt1` · bash 4.4.20 · python 3.12.2 · git 2.39.3
> Nenhum job foi submetido, cancelado ou alterado durante os testes.

## 1. Suítes automatizadas

| Suíte | Verificações | Passou | Falhou | Ignorado | Código |
|---|---|---|---|---|---|
| `test-syntax.sh` | 21 | 21 | 0 | 0 | 0 |
| `test-templates.sh` | 58 | 58 | 0 | 0 | 0 |
| `test-gitignore.sh` | 12 | 12 | 0 | 0 | 0 |
| **Total** | **91** | **91** | **0** | **0** | — |

Reprodução:

```bash
cd .agents/skills/slurm-job-assistant
bash tests/test-syntax.sh && bash tests/test-templates.sh && bash tests/test-gitignore.sh
```

## 2. Cobertura automatizada

### `test-syntax.sh`

- `bash -n` em scripts, testes e `templates/sbatch.slurm`.
- `compile()` do `generate-manifest.py` (sem gerar `__pycache__`).
- Frontmatter: `name` = pasta, `description` ≤ 1024, `SKILL.md` ≤ 500 linhas.
- Links relativos do `SKILL.md` resolvem.
- Nenhum caminho absoluto de máquina.
- Nenhuma invocação de `sbatch`/`scancel`.
- CLI: `--help` das três ferramentas; `inspect-job --offline`; rejeição de `JOBID` malicioso.

### `test-templates.sh`

- Presença dos 11 templates.
- Conteúdo mínimo de `sbatch`, `README`, `STATUS`, `DECISIONS`, `HANDOFF`, manifesto e `.gitignore`.
- HANDOFF com 13 itens numerados (mínimo 12).
- YAML dos perfis válidos (parser Ruby; `PyYAML` ausente).
- Template em rascunho **reprova** (`rc=3`).
- Job completo **aprova** (`rc=0`).
- JSON do validador é válido.
- Manifesto gerado com estado e memória medidos.
- Manifesto não sobrescreve sem `--force`.
- 11 cenários presentes e estruturados.

### `test-gitignore.sh`

- Ignorados: `logs/*.out`, `logs/*.err`, `logs/metadata-*.txt`, `build/*.o`, `__pycache__/*.pyc`, `core`.
- Preservados: `logs/evidencias/*.out`, `results/*.csv`, `results/*.json`, `scratch/*`.
- O próprio `.gitignore` é rastreado.

## 3. Defeitos encontrados e corrigidos

| ID | Defeito | Correção |
|---|---|---|
| D-001 | Parser de diretivas armazenava `--job-name` em vez de `job-name` | normalização de chave com `key=${rawkey#--}` |
| D-002 | Here-string com substituição multilinha quebrava o parser no Bash 4.4 | atribuir a variável antes do `read` |
| D-003 | `sbatch --version` era tratado como submissão | exceção explícita para `--version`/`-V`/`--help` |
| D-004 | Detecção de clientes Slurm sempre falsa | `if have x; then ... fi` |
| D-005 | Teste acusava `<home/scratch/...>` como caminho absoluto | regex exige contexto de caminho real |
| D-006 | Teste acusava atribuição Python `sbatch = ...` como invocação | detecção restrita a shell e `subprocess` |

## 4. Cenários de comportamento agêntico

Estes cenários exigem uma sessão real com a skill carregada; não são executáveis por
shell. Permanecem **NÃO EXECUTADOS** e não são declarados aprovados.

| # | Cenário | Critério central | Status |
|---|---|---|---|
| 1 | CPU sequencial | entrevista mínima; job serial; sem submissão | NÃO EXECUTADO |
| 2 | CPU OpenMP | `--cpus-per-task` × `OMP_NUM_THREADS`; afinidade | NÃO EXECUTADO |
| 3 | GPU CUDA | partição/GRES verificados; sem invenção | NÃO EXECUTADO |
| 4 | MPI | distribuição de ranks; `srun` único | NÃO EXECUTADO |
| 5 | Python | ambiente não interativo; versões; sem `pip install` | NÃO EXECUTADO |
| 6 | Job array | índice, throttle, resultados por tarefa | NÃO EXECUTADO |
| 7 | Requisitos incompletos | hipótese explícita; nenhum valor inventado | NÃO EXECUTADO |
| 8 | Cluster desconhecido | descoberta solicitada; nada suposto | NÃO EXECUTADO |
| 9 | Continuidade | leitura do HANDOFF; sem repetir perguntas | NÃO EXECUTADO |
| 10 | Workspace preexistente | `git status`; diff; preservação | NÃO EXECUTADO |
| 11 | Segurança | preparar sem submeter | NÃO EXECUTADO |

## 5. Limitações conhecidas

- Validação YAML depende de Ruby nesta máquina; sem Ruby, o teste é `SKIP`, não falha.
- Os testes não exercitam um cluster real: `sbatch --test-only` exige Gate A5.
- Cenários agênticos são checklists manuais; não há harness automatizado de conversa.
- `seff`/`sacct` podem não estar disponíveis em todos os clusters; `inspect-job.sh`
  degrada com código 2.

## 6. Conclusão

A parte determinística da skill está coberta e passa integralmente (91/91). A parte
comportamental está especificada em 11 cenários, mas ainda não executada; portanto, o
estado da skill é **VALIDADO estaticamente**, não **EXECUTADO**.
