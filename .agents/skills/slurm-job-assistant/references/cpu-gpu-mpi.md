# Modelos de execução: CPU, GPU, OpenMP e MPI

Escolha o modelo pelos requisitos da aplicação, não pela disponibilidade do cluster.
Depois reconcilie com o perfil verificado.

## 1. Matriz de seleção

| Modelo | Quando | Header essencial |
|---|---|---|
| `cpu-single` | processo único, sem threads | `--nodes=1 --ntasks=1 --cpus-per-task=1` |
| `cpu-openmp` | threads em um processo | `--ntasks=1 --cpus-per-task=N` |
| `cpu-mpi` | ranks distribuídos | `--nodes=N --ntasks-per-node=R --cpus-per-task=1` |
| `hybrid-mpi-openmp` | MPI + threads | `--ntasks-per-node=R --cpus-per-task=T` |
| `gpu-cuda` | um processo, uma GPU | `--gres=gpu:1 --cpus-per-task=N` |
| `gpu-multiple` | várias GPUs | `--gres=gpu:N` ou tarefas por GPU |
| `python` | script/notebook convertido | `--ntasks=1 --cpus-per-task=N` |
| `job-array` | casos independentes | `--array=...` |
| `job-dependency` | pipeline sequencial | `--dependency=afterok:...` |
| `interactive` | exploração curta | `salloc`/`srun --pty` (com autorização) |

Não use MPI para processos que não se comunicam: um job array é mais eficiente.

## 2. OpenMP

```bash
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8

export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
export OMP_PROC_BIND=close
export OMP_PLACES=cores
export OMP_DYNAMIC=FALSE

srun --ntasks=1 --cpu-bind=cores ./programa
```

- `OMP_NUM_THREADS` deve casar com `--cpus-per-task`.
- `OMP_PROC_BIND=close` fixa threads em cores próximos; `spread` distribui por sockets.
- `OMP_DYNAMIC=FALSE` evita variação silenciosa do número de threads.
- Não defina threads maior que CPUs alocadas.

## 3. MPI

```bash
#SBATCH --nodes=2
#SBATCH --ntasks-per-node=32
#SBATCH --cpus-per-task=1

srun --ntasks=64 --cpu-bind=cores ./programa
```

- Prefira `srun`: integra-se ao Slurm e ao PMIx.
- `mpirun` só se o cluster exigir; nunca combine os dois.
- Valide a integração com um programa mínimo (`MPI_Comm_size`, `MPI_Get_processor_name`).
- Distribuição: `--distribution=block:block` (padrão) agrupa ranks; `cyclic` intercala.
- Memória MPI: cada rank tem seu próprio espaço; `--mem-per-cpu` costuma ser mais
  previsível.

## 4. Híbrido MPI + OpenMP

```bash
#SBATCH --nodes=2
#SBATCH --ntasks-per-node=4
#SBATCH --cpus-per-task=8

export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
srun --ntasks=8 --cpus-per-task=8 --cpu-bind=cores ./programa
```

Regra: `ranks_por_no × threads_por_rank ≤ CPUs_por_no`. Exceder gera contenção.
Confirme se a aplicação foi compilada com MPI e OpenMP habilitados.

## 5. GPU

```bash
#SBATCH --partition=<particao-gpu-verificada>
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=8

nvidia-smi -L
test -n "${CUDA_VISIBLE_DEVICES:-}" || { echo "GPU ausente"; exit 3; }
```

- O formato do GRES varia: `gpu:1`, `gpu:<tipo>:1`, `--gpus=1`. Use o verificado.
- `CUDA_VISIBLE_DEVICES` é definido pelo Slurm. Não reordene sem necessidade.
- Confirme `compute capability` antes de fixar `-arch=sm_XX`; binário para arquitetura
  errada falha em runtime, não na compilação.
- Múltiplas GPUs: decida entre **um processo vendo N dispositivos** ou **N tarefas com
  uma GPU cada**. As duas abordagens exigem headers diferentes.
- Para multi-GPU distribuído, confirme suporte a NCCL/RCCL e variáveis do cluster.
- Driver e toolkit compatíveis são pré-requisito do ambiente; registre as versões.

## 6. Python

```bash
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4

source <caminho-verificado>/bin/activate   # venv
# ou: conda activate <env> (verifique se funciona em shell não interativo)

export PYTHONUNBUFFERED=1
export OMP_NUM_THREADS="${SLURM_CPUS_PER_TASK:-1}"
python -u script.py --param <valor>
```

- Ambientes precisam funcionar em shell não interativo.
- Evite `pip install` dentro do job: rede pode não existir e o ambiente muda a cada run.
- Congele dependências (`pip freeze`) e registre no manifesto.
- `PYTHONUNBUFFERED=1` mantém log em tempo real.
- `__pycache__` em `$HOME` somente leitura pode falhar; aponte `PYTHONPYCACHEPREFIX`
  para diretório gravável, se necessário.
- Não assuma GPU só porque o cluster tem: `--gres` precisa ser solicitado e verificado.

## 7. Afinidade e topologia

```bash
lscpu
numactl -H
srun --cpu-bind=verbose ...
```

- `--cpu-bind=cores` fixa em núcleos físicos; `threads` usa hyperthreads.
- `--hint=nomultithread` evita que o Slurm distribua tarefas em SMT.
- Em NUMA, threads que compartilham memória devem ficar no mesmo socket quando possível.
- A topologia do nó pode diferir entre partições: não reutilize binding sem verificar.

## 8. Verificação mínima por modelo

| Modelo | Teste mínimo |
|---|---|
| serial | executa e retorna 0 |
| OpenMP | imprime `omp_get_max_threads()` esperado |
| MPI | imprime número de ranks e hostnames |
| CUDA | `nvidia-smi` + kernel trivial + verificação de erro |
| Python | importa dependências e imprime versões |
| híbrido | ranks × threads reportados coerentes |

Teste que não verifica o paralelismo não valida a configuração.

## 9. Erros comuns

| Sintoma | Causa provável |
|---|---|
| threads = 1 | `OMP_NUM_THREADS` não exportado ou sobrescrito |
| ranks duplicados | `srun` + `mpirun` juntos |
| GPU não encontrada | GRES não solicitado ou formato errado |
| desempenho pior com mais ranks | oversubscription ou comunicação dominante |
| `MPI_Init` falha | módulo MPI incompatível com o launcher |
| Python não acha pacote | ambiente não ativado no shell do job |
