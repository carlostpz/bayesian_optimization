# Job: <slug>

> Estado: **RASCUNHO** | Skill: `slurm-job-assistant` | Última atualização: <AAAA-MM-DD>

## 1. Objetivo

<O que este job produz e por quê. Uma frase verificável.>

## 2. Aplicação

| Item | Valor | Origem |
|---|---|---|
| Nome | <...> | <usuário/repositório> |
| Linguagem | <C/C++/Python/Fortran/CUDA> | |
| Fonte | `<caminho>` | |
| Executável | `<caminho>` | |
| Versão/commit | `<hash>` | |

## 3. Requisitos aprovados (A0)

| ID | Requisito | Tipo | Origem |
|---|---|---|---|
| R-001 | <...> | funcional | <usuário> |

## 4. Recursos (plano A2)

| Recurso | Valor | Base | Status |
|---|---|---|---|
| Partição | <...> | perfil | VERIFICADO |
| Nós | <n> | requisito | FORNECIDO |
| Tarefas | <n> | modelo de paralelismo | ESTIMADO |
| CPUs/tarefa | <n> | | |
| Memória | <X>G | | |
| GPU | <n> | | |
| Tempo | <HH:MM:SS> | | |

Campos `ESTIMADO` precisam de execução piloto.

## 5. Pré-requisitos

- [ ] Ambiente/módulos: <...>
- [ ] Dados de entrada: `<caminho>` (<tamanho>)
- [ ] Diretório de saída gravável
- [ ] Executável compilado e testado localmente

## 6. Preparação

```bash
# comandos para preparar o diretório e os dados
mkdir -p jobs/<slug>/logs jobs/<slug>/results
```

## 7. Validação (antes de submeter)

```bash
bash -n sbatch.slurm
bash .agents/skills/slurm-job-assistant/scripts/validate-sbatch.sh sbatch.slurm
```

| Verificação | Resultado |
|---|---|
| Sintaxe | <APROVADO/REPROVADO/NÃO VERIFICADO> |
| Diretivas × perfil | |
| Caminhos e executável | |
| `sbatch --test-only` | <não executado / autorizado em ...> |

## 8. Submissão

> Requer aprovação explícita (Gate A6). Nunca executar automaticamente.

```bash
sbatch sbatch.slurm
```

## 9. Monitoramento

```bash
squeue -u "$USER"
scontrol show job <JOBID>
sacct -j <JOBID> --format=JobID,State,ExitCode,Elapsed,MaxRSS
seff <JOBID>
```

## 10. Resultados

| Artefato | Caminho | Descrição |
|---|---|---|
| stdout | `logs/<nome>-<JobID>.out` | |
| stderr | `logs/<nome>-<JobID>.err` | |
| saída | `results/<...>` | |

## 11. Limitações conhecidas

- <...>

## 12. Aprovações

| Gate | Data | Escopo | Decisão |
|---|---|---|---|
| A0 | | requisitos | |
| A1 | | cluster | |
| A2 | | recursos | |
| A3 | | criação dos arquivos | |
| A6 | | submissão | |
