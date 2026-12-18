# Reprodutibilidade e evidência

Um resultado só é evidência se outra pessoa conseguir reproduzir a condição em que foi
obtido. Registre antes de executar, não depois de lembrar.

## 1. Metadados mínimos

Antes do cálculo, grave em `execution-manifest.md` ou em arquivo de metadados:

| Grupo | Campos |
|---|---|
| Identidade | `JobID`, nome do job, usuário, data/hora de início, partição |
| Código | repositório, `git rev-parse HEAD`, `git status --porcelain`, versão/tag |
| Ambiente | módulos (`module list`), compilador, MPI, CUDA, Python e pacotes, Spack |
| Hardware | modelo de CPU, sockets, threads, memória, GPU (modelo, UUID, driver, CC) |
| Configuração | `scontrol show job`, `--mem`, `--time`, GRES, `OMP_NUM_THREADS` |
| Entrada | arquivo, tamanho, checksum, parâmetros |
| Saída | arquivos, caminho, tamanho, checksum quando aplicável |

Comandos úteis:

```bash
git rev-parse HEAD; git status --porcelain
module list 2>&1
lscpu; numactl -H 2>/dev/null
nvidia-smi -q 2>/dev/null | head -80
sbatch --version; scontrol show job "$SLURM_JOB_ID"
python -V 2>&1; pip freeze 2>/dev/null
sha256sum entrada.dat
```

## 2. Manifesto: previsto × medido

`execution-manifest.md` tem duas naturezas de dado e não podem se misturar:

| Campo | Previsto | Medido | Fonte |
|---|---|---|---|
| tempo | `--time` | `Elapsed` | `sacct` |
| memória | `--mem` | `MaxRSS` | `sacct`/`seff` |
| CPUs | `--cpus-per-task` | `AllocCPUS` | `sacct` |
| GPU | `--gres` | `nvidia-smi` | log |
| estado | — | `State`/`ExitCode` | `sacct` |

Campo sem medição fica vazio ou `NÃO MEDIDO`. Nunca copie o previsto para a coluna
"medido".

## 3. Níveis de evidência

| Nível | Onde foi obtido | Vale para |
|---|---|---|
| `ESTIMATIVA` | cálculo/análise | planejamento, nunca conclusão |
| `LOCAL` | nó de login | sanidade de build, não desempenho |
| `SLURM-CPU` | partição CPU | medição de CPU |
| `SLURM-GPU` | nó GPU | medição de GPU |
| `MULTI-NODE` | ≥ 2 nós | escalabilidade |

Declarar desempenho com base em `LOCAL` é erro metodológico.

## 4. Comparação CPU × GPU justa

Para afirmar que uma arquitetura é mais rápida, equalize:

- **Mesmo problema** e mesmo tamanho de entrada.
- **Mesma precisão** numérica (float × double muda tudo).
- **Mesmo número de iterações** ou mesmo critério de convergência.
- **Mesmo trabalho**: compare kernel com kernel e end-to-end com end-to-end.
- **Warmup** separado da medição (GPU tem custo de inicialização).
- **Repetições** suficientes; reporte mediana e dispersão, não o melhor caso.
- **Tolerância de erro** declarada; resultado rápido e errado não é resultado.
- **Tempo total** incluindo transferência de dados e inicialização, quando a conclusão
  for sobre a aplicação e não sobre o kernel.

Se as condições não forem equivalentes, escreva "comparação não equivalente" em vez de
um número de speedup.

## 5. Determinismo e variabilidade

- Fixe seeds de geração aleatória.
- Registre flags que afetam resultado (`-ffast-math`, `--use_fast_math`, `-O3`).
- Reduções em ponto flutuante podem variar com a ordem de soma; declare tolerância.
- Nó compartilhado, frequência variável e contenção de I/O afetam medições. Registre se o
  nó estava exclusivo.
- Uma execução isolada não estabelece desempenho; mínimo de repetições deve ser
  justificado.

## 6. O que versionar

| Versionar | Não versionar |
|---|---|
| `sbatch.slurm` e scripts | binários compilados |
| `README.md`, `STATUS.md`, `DECISIONS.md`, `HANDOFF.md` | dados brutos grandes |
| `execution-manifest.md` | logs volumosos (referencie o caminho) |
| resultados curados pequenos | caches e temporários |
| `pip freeze`/`spack.lock`/lista de módulos | credenciais |

## 7. Fechamento de uma execução

- [ ] `JobID` e estado final registrados.
- [ ] Tempo, memória e GPU medidos com fonte.
- [ ] Artefatos listados com caminho.
- [ ] Commit do código citado.
- [ ] Previsto × medido preenchido.
- [ ] Limitações e condições experimentais descritas.
- [ ] `STATUS.md` e `HANDOFF.md` atualizados.

Sem esses itens, o job foi executado, mas o resultado não é reproduzível.
