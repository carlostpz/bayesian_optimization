# Integração Spack × Slurm

Referência das fases F5–F6. Objetivo: job reproduzível, com ambiente resolvido e
evidência auditável.

## 1. Inventariar o scheduler antes de escrever job

```bash
sinfo -N -o "%N %P %t %c %m %G"     # nós, partições, cpus, memória, GRES
scontrol show partition            # limites de tempo, nós permitidos
scontrol show node <nome>          # detalhes do nó
squeue -u "$USER"                  # jobs próprios
sbatch --version
```

Do inventário saem: nome exato da partição, presença de `--gres=gpu:N` versus `--gpus`,
memória real, CPUs por nó, tempo máximo e política de compartilhamento.

Nunca copie um script de outro cluster sem reconciliar esses campos.

## 2. Estrutura de um job correto

```bash
#!/bin/bash
#SBATCH --job-name=app-cpu
#SBATCH --partition=cpu
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=8
#SBATCH --time=00:10:00
#SBATCH --output=reports/%x-%j.out
#SBATCH --error=reports/%x-%j.err

set -euo pipefail
source "${SLURM_SUBMIT_DIR:-$PWD}/scripts/slurm-common.sh"
write_metadata "reports/metadata-${SLURM_JOB_ID}.txt"
srun --ntasks=1 --cpu-bind=cores ./build/app --n "${N:-1024}" --reps "${REPS:-3}"
```

Regras embutidas:

- `set -euo pipefail` sempre; não remova para "fazer passar".
- Caminho derivado de `SLURM_SUBMIT_DIR`; submissão a partir da raiz do projeto.
- Ambiente carregado por um script único (`slurm-common.sh` → `env-common.sh`).
- Saída e erro em arquivo versionável por job ID.
- Metadados gravados **antes** da medição.

## 3. Ativar Spack dentro do job

Shell de batch não é interativo: as funções do Spack precisam ser carregadas.

```bash
source "$(spack location -r)/share/spack/setup-env.sh"
spack env activate "$SLURM_SUBMIT_DIR/hpc-ia"
```

Proibido no job:

- `spack spec`, `spack concretize`, `spack install`, `spack external find --all`
  (tentam bootstrap/rede e travam em nó sem saída externa);
- ativar ambiente por caminho improvisado que não existe no nó;
- confiar em `nvcc` no `PATH` sem exportar o prefixo do externo.

O prefixo do externo vem do `spack.lock` (código em
`./environment-management.md`). O job lê o lock, não resolve spec.

## 4. srun, mpirun e tarefas

| Cenário | Launcher recomendado | Observação |
|---|---|---|
| 1 processo CPU | `srun --ntasks=1` | afinidade com `--cpu-bind=cores` |
| 1 processo, várias threads | `srun --ntasks=1 --cpus-per-task=N` | `OMP_NUM_THREADS=N` |
| N ranks MPI | `srun --ntasks=N` | confirmar integração MPI × Slurm no cluster |
| GPU | `srun ... --gres=gpu:1` no header | `CUDA_VISIBLE_DEVICES` é definido pelo Slurm |

Se `mpirun` for necessário, verifique se o cluster exige variáveis específicas de PMIx;
caso contrário, dois lançadores no mesmo job geram processos duplicados.

## 5. GPU no header

```bash
#SBATCH --partition=gpu
#SBATCH --gres=gpu:1          # ou gpu:2
#SBATCH --nodelist=<no-gpu>   # se a partição tiver mais de um nó
```

Confirme o formato no cluster. Algumas instalações usam `--gpus=1`; outras exigem
`--gres=gpu:a2:1`. Não presuma que `gpu:2` funciona só porque existem duas placas.

Dentro do job:

```bash
nvidia-smi -L
echo "$CUDA_VISIBLE_DEVICES"
```

O job deve falhar explicitamente se a GPU esperada não estiver visível.

## 6. Metadados mínimos de execução

Sem estes campos, o resultado não é evidência:

```bash
job_id, job_name, node (hostname -f), partition, gres,
cuda_visible_devices, cpus_per_task, omp_num_threads, openblas_num_threads,
openblas (versão e variantes), cuda_prefix, nvcc --version,
nvidia-smi (index, name, uuid, driver_version, compute_cap, memory.total),
spack --version, date
```

Grave em `reports/metadata-<modo>-<jobid>.txt` antes do cálculo. Se o job falhar no
meio, o metadado já existe.

## 7. Níveis de evidência

| Nível | Onde | Vale para |
|---|---|---|
| `LOCAL` | nó de login | sanity check de build/link apenas |
| `SLURM-CPU` | partição de CPU | medição de CPU |
| `SLURM-GPU` | nó GPU, 1 dispositivo | medição de 1 GPU |
| `SLURM-MULTI-GPU` | nó GPU, 2+ dispositivos | medição multi-GPU no mesmo nó |

Benchmark no nó de login/gerenciamento não é evidência de desempenho.

## 8. Diagnóstico de job

```bash
squeue -u "$USER"
scontrol show job <jobid>
sacct -j <jobid> --format=JobID,State,Elapsed,MaxRSS,ExitCode
cat reports/<job>-<jobid>.err
```

| Sintoma | Causa provável |
|---|---|
| `error: submeta o job a partir da raiz do projeto` | `SLURM_SUBMIT_DIR` errado |
| `spack: command not found` | `setup-env.sh` não carregado |
| job trava sem output | `spack spec`/bootstrap no nó ou espera de rede |
| `cuda: command not found` / `nvcc` ausente | externo não exportado |
| `CUDA_VISIBLE_DEVICES` vazio | GRES não alocado ou nó errado |
| resultado muito abaixo do esperado | oversubscription, nó compartilhado, afinidade |

## 9. Aprovação antes de submeter

Submissão consome recurso compartilhado. Antes de `sbatch`, apresente: partição, nº de
nós, CPUs, GPUs, tempo estimado, quantidade de jobs e impacto esperado na fila
(Gate A4). Não use `srun` interativo fora de nó já alocado.
