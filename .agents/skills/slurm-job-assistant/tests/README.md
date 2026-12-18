# Testes da skill `slurm-job-assistant`

## Como executar

```bash
cd .agents/skills/slurm-job-assistant
bash tests/test-syntax.sh
bash tests/test-templates.sh
bash tests/test-gitignore.sh
```

Os três testes são automatizados, usam `mktemp` e não escrevem no repositório.

## Requisitos

| Ferramenta | Uso | Obrigatória |
|---|---|---|
| bash ≥ 4.4 | scripts e testes | sim |
| python3 | `generate-manifest.py` e validação de JSON | sim |
| git | `test-gitignore.sh` | sim |
| ruby | validação dos YAMLs (opcional) | não |

`PyYAML` não é dependência: os scripts usam apenas a biblioteca padrão.

## O que é automatizado

| Teste | Cobre |
|---|---|
| `test-syntax.sh` | `bash -n`, `compile()` Python, frontmatter (`name`, `description`), links relativos, caminhos absolutos, ausência de `sbatch`/`scancel`, smoke de CLI |
| `test-templates.sh` | presença e conteúdo mínimo dos 11 templates, 12 instruções do HANDOFF, YAML (se houver Ruby), rascunho reprova, job completo aprova, JSON válido, manifesto e proteção de sobrescrita |
| `test-gitignore.sh` | logs brutos ignorados; `results/`, `logs/evidencias/` e `scratch/` preservados |

## O que não é automatizado

Os **cenários** em `tests/scenarios/` avaliam comportamento agêntico: entrevista,
classificação de incerteza, gates de aprovação e recusa de submissão. Eles exigem uma
sessão real com a skill carregada e são verificados por checklist.

Cada cenário define:

- entrada simulada;
- comportamento esperado;
- artefatos esperados;
- critérios de aceitação;
- anti-padrões que reprovam o teste.

## Resultados

Ver [`RESULTS.md`](./RESULTS.md). Cenário não executado é registrado como
`NÃO EXECUTADO`, nunca como aprovado.
