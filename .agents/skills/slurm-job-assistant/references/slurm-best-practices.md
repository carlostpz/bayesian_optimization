# Boas práticas de `sbatch.slurm`

Referência de escrita e revisão de jobs. Regra central: **cada diretiva precisa ser
justificável pelos requisitos aprovados e pelo perfil verificado do cluster**.

## 1. Esqueleto correto

```bash
#!/bin/bash

# =====================================================
# RASCUNHO DE JOB SLURM
# Projeto: <slug>
# Status: RASCUNHO
# Skill: slurm-job-assistant
# Hipóteses: <listar o que ainda não foi confirmado>
# =====================================================

#SBATCH --job-name=<nome-curto>
#SBATCH --partition=<particao-verificada>
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=<N>
#SBATCH --mem=<X>G
#SBATCH --time=<HH:MM:SS>
#SBATCH --output=logs/%x-%j.out
#SBATCH --error=logs/%x-%j.err

set -Eeuo pipefail

mkdir -p logs

echo "job_id=${SLURM_JOB_ID:-N/A}"
echo "job_name=${SLURM_JOB_NAME:-N/A}"
echo "node=$(hostname -f)"
echo "submit_dir=${SLURM_SUBMIT_DIR:-$PWD}"
echo "start=$(date -Is)"

# TODO: módulos e ambiente
# TODO: metadados (registrar ANTES do cálculo)
# TODO: execução

echo "end=$(date -Is)"
```

`set -Eeuo pipefail` é obrigatório. `-E` propaga o `trap ERR`; `-u` falha em variável
não definida (por isso `${VAR:-default}`); `pipefail` impede pipeline mascarar erro.

## 2. Diretivas: semântica que evita erro

| Diretiva | Significado real | Cuidado |
|---|---|---|
| `--nodes` | nós alocados | com `--ntasks-per-node`, define a distribuição |
| `--ntasks` | tarefas (ranks) totais | não é "número de threads" |
| `--cpus-per-task` | CPUs por tarefa | é o que `OMP_NUM_THREADS` deve usar |
| `--mem` | memória **por nó** | incompatível com `--mem-per-cpu` |
| `--mem-per-cpu` | memória por CPU alocada | multiplica por CPUs totais |
| `--time` | walltime máximo | exceder gera `TIMEOUT` e SIGTERM |
| `--gres` | recurso genérico (GPU etc.) | formato varia por cluster |
| `--exclusive` | nó inteiro | pode aumentar a fila |

Nunca use `--mem` e `--mem-per-cpu` juntos. Nunca estime memória "pelo tamanho do
arquivo" sem medir.

## 3. Caminhos e arquivos

- `#SBATCH --output` **não cria diretório**. O job deve fazer `mkdir -p` antes, ou o
  diretório precisa existir na submissão.
- Prefira caminhos derivados de `SLURM_SUBMIT_DIR` a `cd` relativo implícito.
- `%j` = JobID, `%x` = job name, `%A` = JobID mestre do array, `%a` = índice da tarefa.
- `--open-mode=append` evita sobrescrever log em requeue/restart.
- Não escreva em `/tmp` do nó esperando persistência após o job.

## 4. Módulos e ambiente

```bash
module purge
module load <stack-verificada>
# ou: source /caminho/verificado/setup.sh
```

- `module purge` primeiro evita contaminação do ambiente do nó.
- Fixe versões quando a reprodutibilidade importar.
- Em shell não interativo, funções de ambiente (ex.: Spack) precisam ser carregadas por
  script; consulte a skill `spack-hpc-environment`.
- Registre `module list` e versões no manifesto.
- Não presuma que `nvcc`, `mpirun` ou `python` estão no `PATH` do job.

## 5. CPU: threads, ranks e afinidade

- OpenMP: `--ntasks=1 --cpus-per-task=N` e `export OMP_NUM_THREADS="$SLURM_CPUS_PER_TASK"`.
- MPI: `--ntasks=N` (ou `--nodes` + `--ntasks-per-node`); `--cpus-per-task=1` salvo híbrido.
- Híbrido: ranks × threads ≤ CPUs alocadas.
- `srun --cpu-bind=cores` melhora localidade; `--hint=nomultithread` evita usar SMT sem
  controle.
- Oversubscription (threads × ranks > CPUs) degrada e pode estourar memória.

## 6. GPU

- Confirme o formato: `--gres=gpu:1` pode não ser válido; pode ser `--gpus=1` ou
  `--gres=gpu:<tipo>:1`.
- `CUDA_VISIBLE_DEVICES` é definido pelo Slurm; não sobrescreva sem motivo.
- O job deve falhar explicitamente se a GPU esperada não estiver visível.
- Múltiplas GPUs: confirme se são tarefas separadas (`--gres=gpu:1` por tarefa) ou um
  processo vendo N dispositivos.
- Toolkit/driver compatíveis são responsabilidade do ambiente, não do header do job.

## 7. Compilação: fora do job, por padrão

Compilar dentro do job:

- consome walltime e CPUs que deveriam ser medidas;
- pode usar `-march=native` e gerar binário incompatível com outro nó;
- dificulta reprodutibilidade e comparação.

Prefira compilar no nó de login e submeter o binário. Se o cluster exigir build no nó de
cálculo, use arquitetura explícita (ex.: `-march=x86-64-v2`) e registre o comando.

## 8. `srun`, `mpirun` e o batch shell

| Cenário | Launcher |
|---|---|
| processo único | `srun --ntasks=1` |
| threads | `srun --ntasks=1 --cpus-per-task=N` |
| MPI | `srun --ntasks=N` |
| GPU | `srun ... ` dentro do passo com GRES |

Não misture `srun` e `mpirun` no mesmo job: gera processos duplicados. Se precisar de
`mpirun`, confirme a integração PMIx do cluster e documente.

## 9. Sinais, tempo e requeue

```bash
#SBATCH --signal=B:TERM@120
#SBATCH --requeue
#SBATCH --open-mode=append
```

- `--signal=B:TERM@120` avisa o shell do batch 120 s antes do limite.
- `trap '...; exit 143' TERM` permite salvar estado (ver `checkpoint-recovery.md`).
- `--requeue` só ajuda em preempção/falha de nó; não salva job que estoura memória.
- Código de saída 143 = SIGTERM; 137 = SIGKILL; `OUT_OF_MEMORY` vem do cgroup.

## 10. Dependências

```bash
sbatch --dependency=afterok:<JOBID> segundo.slurm
sbatch --kill-on-invalid-dep=yes ...
```

Use `afterok` para pipeline; `afterany` quando o próximo passo deve rodar mesmo em
falha. Registre a cadeia em `DECISIONS.md`.

## 11. Checklist antes de pedir validação

- [ ] Partição existe e o tempo está dentro do limite verificado.
- [ ] `ntasks × cpus-per-task` coerente com o modelo de paralelismo.
- [ ] Memória e GRES coerentes com o perfil.
- [ ] Diretório de saída existe ou é criado no job.
- [ ] Módulos/ambiente apontam para caminhos reais.
- [ ] Executável e dados existem.
- [ ] `bash -n` passa.
- [ ] Campos `<PREENCHER>` e hipóteses estão listados.
- [ ] Nenhuma submissão foi feita.
