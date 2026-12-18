# Job arrays

Use array quando os casos são **independentes**. Para trabalho acoplado, use MPI ou
dependências explícitas.

## 1. Sintaxe

```bash
#SBATCH --array=1-100          # 100 tarefas
#SBATCH --array=0-99%10        # 100 tarefas, no máximo 10 simultâneas
#SBATCH --array=1-20:2         # passo 2
#SBATCH --array=1,5,9          # lista explícita
```

- `%N` limita concorrência — útil para licenças, I/O e cotas.
- O limite de tamanho do array (`MaxArraySize`) e de submissões (`MaxSubmitJobs`) varia
  por cluster. Confirme antes de propor milhares de tarefas.

## 2. Variáveis disponíveis

| Variável | Conteúdo |
|---|---|
| `SLURM_ARRAY_TASK_ID` | índice da tarefa atual |
| `SLURM_ARRAY_JOB_ID` | JobID mestre |
| `SLURM_ARRAY_TASK_COUNT` | total de tarefas do array |
| `SLURM_ARRAY_TASK_MIN` / `MAX` | faixa do array |

O índice não é necessariamente 0-based: depende do que você declarou. Valide a faixa
antes de usá-lo como posição de arquivo.

## 3. Mapear índice → parâmetro

### Arquivo de parâmetros (uma linha por caso)

```bash
PARAMS="params.txt"
line=$(sed -n "${SLURM_ARRAY_TASK_ID}p" "$PARAMS")
[ -n "$line" ] || { echo "índice sem parâmetro: $SLURM_ARRAY_TASK_ID"; exit 4; }
```

Cuidados: linhas vazias, cabeçalho, comentários e CRLF deslocam o índice. Prefira um
arquivo gerado por script, sem cabeçalho, ou um CSV lido por Python.

### Python

```python
import os, sys
idx = int(os.environ.get("SLURM_ARRAY_TASK_ID", "0"))
linhas = [l.strip() for l in open("params.txt") if l.strip()]
param = linhas[idx]
```

## 4. Saída e logs por tarefa

```bash
#SBATCH --output=logs/%x-%A_%a.out
#SBATCH --error=logs/%x-%A_%a.err
```

- `%A` distingue o array; `%a` distingue a tarefa.
- Se cada tarefa grava arquivos, use subdiretório por índice:

```bash
OUT="results/task-${SLURM_ARRAY_TASK_ID}"
mkdir -p "$OUT"
```

- Nunca faça todas as tarefas escreverem no mesmo arquivo sem coordenação.
- Consolide depois com um job de dependência (`afterany`/`afterok`).

## 5. Retomar apenas o que falhou

```bash
# lista de índices falhos obtida de sacct
sacct -j <ARRAY_JOBID> --format=JobID,State,ExitCode
sbatch --array=7,19,42 sbatch.slurm
```

- Reexecute apenas os índices com falha, não o array inteiro.
- Registre a lista no `DECISIONS.md` e no manifesto.
- Se a falha for sistemática (ambiente, caminho), corrija a causa antes de reenviar.

## 6. Dependências com arrays

```bash
sbatch --dependency=afterok:<ARRAY_JOBID> consolidar.slurm
```

- `afterok` no array mestre espera todas as tarefas com sucesso.
- `afterany` roda mesmo com falhas — útil para consolidar resultados parciais.
- Um array que falha parcialmente pode deixar o `afterok` bloqueado para sempre;
  decida conscientemente entre `afterok` e `afterany`.

## 7. Quando não usar array

| Situação | Alternativa |
|---|---|
| tarefas se comunicam | MPI |
| uma tarefa depende do resultado de outra | `--dependency` |
| número de casos é pequeno e heterogêneo | jobs separados, mais legíveis |
| cada caso precisa de hardware diferente | jobs separados com partições distintas |

Array não é paralelismo: as tarefas não se enxergam e não compartilham memória.

## 8. Checklist

- [ ] Faixa do array e índice base conferem com o arquivo de parâmetros.
- [ ] `%A_%a` nos logs.
- [ ] Saídas em diretórios distintos por tarefa.
- [ ] `%N` definido se houver licença/IO/cota.
- [ ] Limite de array confirmado no cluster.
- [ ] Estratégia de consolidação e de reenvio definida.
- [ ] Total de tarefas × recursos cabe na política do usuário.
