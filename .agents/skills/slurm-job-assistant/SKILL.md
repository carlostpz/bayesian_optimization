---
name: slurm-job-assistant
description: 'Planejar, preparar, validar e documentar jobs HPC no SLURM. Use quando precisar: escrever ou revisar sbatch.slurm, escolher partição e GPU, dimensionar nós, tarefas, CPUs, memória e tempo, configurar OpenMP, MPI, CUDA ou Python, criar job array ou dependências, interpretar squeue, scontrol, sacct e seff, diagnosticar PENDING, FAILED, TIMEOUT e OUT_OF_MEMORY, estimar recursos a partir de execução piloto, registrar reprodutibilidade e retomar trabalho por HANDOFF. Gatilhos: Slurm, sbatch, srun, squeue, sacct, seff, partição, GRES, GPU, CUDA, OpenMP, MPI, job array, checkpoint, HPC, cluster, fila, submissão, walltime, memória.'
argument-hint: 'Descreva a aplicação, o cluster/partição de destino e o que já se sabe sobre CPU, GPU, memória e tempo.'
---

# Slurm Job Assistant

Converte um requisito computacional em um **job SLURM reprodutível, validado e
documentado**, com governança explícita e sem submeter nada sem autorização.

A saída não é "um arquivo `.slurm`". A saída é uma pasta de job com submissão em
rascunho, decisões registradas, estado atual, manifesto de execução e handoff que outro
agente consegue retomar.

## Quando usar

- Escrever, revisar ou depurar um `sbatch.slurm` para CPU, GPU, MPI, OpenMP ou Python.
- Decidir partição, nós, tarefas, CPUs por tarefa, memória, tempo e GRES.
- Interpretar `squeue`, `scontrol show job`, `sacct`, `seff` e corrigir um job com falha.
- Planejar execução piloto e refinar recursos com base em medições.
- Organizar job array, dependências entre jobs, checkpoint e retomada.
- Registrar uma execução de forma reprodutível (hardware, ambiente, parâmetros, logs).
- Continuar um trabalho interrompido a partir de `HANDOFF.md`/`STATUS.md`.

## Quando não usar

- Construir ou reconciliar ambiente Spack, CUDA/MPI/BLAS institucional → skill
  `spack-hpc-environment`.
- Administrar o cluster (partições, nós, drivers, `sacctmgr`, `scontrol update`,
  configuração do scheduler). Fora de escopo por definição.
- Submissão, cancelamento ou exclusão de jobs sem pedido explícito do usuário.

## Regra de ouro

**Não gere um `sbatch.slurm` imediatamente.** Primeiro entenda o problema, classifique
o que é fato e o que é hipótese, descubra o cluster e apresente o plano.

Toda informação deve ser marcada:

| Marca | Significado |
|---|---|
| **VERIFICADO** | lido de saída de comando, arquivo ou documentação oficial |
| **FORNECIDO** | declarado pelo usuário, ainda não confirmado |
| **ESTIMADO** | hipótese fundamentada, a validar em execução piloto |
| **DESCONHECIDO** | sem informação; exige pergunta ou investigação |

Estimativa nunca vira fato por repetição. Placeholder no job é `<PREENCHER>`.

## Estados do projeto

| Estado | Critério objetivo |
|---|---|
| **RASCUNHO** | arquivos gerados, campos pendentes e hipóteses marcadas |
| **VALIDADO** | sintaxe e coerência verificadas; nenhuma submissão real realizada |
| **EXECUTADO** | job submetido, `JobID` e medições registradas no manifesto |

`VALIDADO` não significa "vai rodar": significa "as verificações listadas passaram".
Nunca declare resultados sem execução real.

## Fluxo operacional

### F0 — Contexto e continuidade

1. Leia as regras permanentes aplicáveis (`AGENTS.md` ou equivalente).
2. Se existirem, leia `HANDOFF.md`, `STATUS.md`, `DECISIONS.md`, `README.md` e o
   `sbatch.slurm` atual **antes** de perguntar qualquer coisa.
3. Verifique o estado real dos itens dinâmicos (fila, arquivos, versões); documento
   divergente da realidade é sinal para atualizar o handoff, não para ignorar.
4. Identifique o diretório do projeto e se ele já contém job em rascunho.

Saída: escopo, estado atual e pendências em uma lista curta.

### F1 — Entrevista progressiva

Uma pergunta por vez, começando pelo objetivo. Cubra apenas o que ainda não se sabe:

| Categoria | O que descobrir |
|---|---|
| Objetivo | o que a aplicação faz, resultado esperado, execução única ou repetida |
| Aplicação | linguagem, compilador, bibliotecas, dependências, ambiente |
| Paralelismo | serial, OpenMP, MPI, CUDA, MPI+OpenMP, vários casos independentes |
| Escala | nós, tarefas, CPUs/tarefa, GPUs, memória, tempo |
| Dados | volume, origem, destino, `$HOME`/scratch, política de retenção |
| Restrições | sem internet no nó, cota, janela de manutenção, aprovação exigida |

Não faça formulário longo. Se o usuário não souber um valor, proponha uma estimativa
marcada como **ESTIMADO** e diga como validá-la.

Saída: requisitos aprovados (Gate A0).

### F2 — Descoberta do cluster

Prefira fatos verificados a suposições. Use comandos somente leitura e registre as
saídas; o roteiro está em [`./references/cluster-discovery.md`](./references/cluster-discovery.md).

Sem acesso ao cluster, peça as saídas ao usuário ou use um perfil em `profiles/`
com proveniência e data. O que não pôde ser verificado fica marcado como tal.

Saída: caracterização aprovada (Gate A1) e perfil atualizado.

### F3 — Modelo de execução e plano de recursos

Escolha o modelo (cpu-single, cpu-openmp, cpu-mpi, gpu-cuda, gpu-multiple,
hybrid-mpi-openmp, python, job-array, job-dependency, interactive) conforme
[`./references/cpu-gpu-mpi.md`](./references/cpu-gpu-mpi.md) e dimensione com
[`./references/resource-estimation.md`](./references/resource-estimation.md).

Apresente: modelo, diretivas propostas, justificativa, riscos, alternativas e o que
ainda é hipótese. Saída: plano aprovado (Gate A2).

### F4 — Geração dos arquivos

Crie **uma pasta por experimento**, nunca direto na raiz do repositório sem autorização:

```text
jobs/<slug>/
├── sbatch.slurm
├── README.md
├── STATUS.md
├── DECISIONS.md
├── HANDOFF.md
├── execution-manifest.md
├── .gitignore
└── logs/
```

Use os templates em `./templates/`. O job é **rascunho**: comentários explicam cada
bloco, campos pendentes usam `<PREENCHER>` e a seção de hipóteses lista o que falta
confirmar. Regras de escrita em
[`./references/slurm-best-practices.md`](./references/slurm-best-practices.md).

Arquivos existentes não são sobrescritos: apresente o diff e peça aprovação
(Gate A3 para criação, Gate A4 para alteração).

### F5 — Validação estática e, se autorizado, no cluster

1. `bash -n sbatch.slurm` e auditoria de diretivas com
   `./scripts/validate-sbatch.sh` (não executa `sbatch`).
2. Confira coerência com o perfil: partição existe, tempo dentro do limite, GRES no
   formato do cluster, memória compatível, caminhos existem.
3. `sbatch --test-only` **somente** com autorização explícita (Gate A5).

Classifique: APROVADO · APROVADO COM RESSALVAS · REPROVADO · NÃO VERIFICADO.
Validação sintática não é validação de execução.

### F6 — Execução, monitoramento e otimização

Somente com autorização explícita e específica (Gate A6):

```bash
sbatch sbatch.slurm
squeue -u "$USER"
scontrol show job <JOBID>
sacct -j <JOBID> --format=JobID,JobName,State,Elapsed,MaxRSS,ExitCode
seff <JOBID>
```

Registre `JobID`, estado final, tempo, memória e artefatos no
`execution-manifest.md` (previsto × medido). Diagnóstico em
[`./references/troubleshooting.md`](./references/troubleshooting.md).

Após uma execução real, proponha ajuste de recursos apenas com evidência e preserve a
configuração anterior para comparação.

### F7 — Reprodutibilidade e encerramento

Preencha o manifesto, atualize `STATUS.md`, `DECISIONS.md` e `HANDOFF.md`. Critérios
em [`./references/reproducibility.md`](./references/reproducibility.md). Nunca afirme
que uma arquitetura é mais rápida sem comparar condições equivalentes.

## Governança — gates obrigatórios

| Gate | Aprova | Nunca presuma |
|---|---|---|
| A0 | requisitos levantados | — |
| A1 | caracterização do cluster | aprovação de A0 não cobre A1 |
| A2 | plano de recursos e modelo | — |
| A3 | criação dos arquivos do job | — |
| A4 | alteração de arquivo existente | diff apresentado item a item |
| A5 | validação remota (`--test-only`, comandos no cluster) | — |
| A6 | `sbatch` | autorização para preparar não autoriza submeter |
| A7 | `scancel` e exclusão de arquivos | — |

Uma aprovação vale para **uma** operação. Não a estenda a operações futuras.

## Segurança

- Proibido sem autorização: `sbatch`, `srun` interativo, `scancel`, `scontrol update`,
  `sacctmgr`, edição de configuração do cluster, remoção de arquivos.
- Proibido mascarar erro: não remova `set -euo pipefail` para "fazer passar".
- Não invente partição, módulo, versão, limite de tempo, quantidade de GPU ou caminho.
- Não coloque dados sensíveis em logs, manifesto ou commit.
- Não compile no job o que deveria estar compilado antes, salvo se o cluster exigir e
  isso estiver documentado.

## Continuidade entre sessões

Ao retomar:

1. Leia `AGENTS.md` aplicável, `HANDOFF.md`, `STATUS.md`, `DECISIONS.md`, `README.md`.
2. Inspecione o `sbatch.slurm` e verifique `git status` antes de modificar.
3. Revalide o estado dinâmico (`squeue`, arquivos, ambiente).
4. Não repita perguntas já respondidas; não reverta decisão aprovada sem justificar.
5. Retome na primeira pendência e atualize os documentos ao concluir cada etapa.

## Artefatos empacotados

Templates em `./templates/`: `sbatch.slurm`, `README.md`, `STATUS.md`, `DECISIONS.md`,
`HANDOFF.md`, `execution-manifest.md`, `.gitignore` e `cluster-profile/*.yaml`.

| Script | Uso |
|---|---|
| [`./scripts/validate-sbatch.sh`](./scripts/validate-sbatch.sh) | validação estática; nunca executa `sbatch` |
| [`./scripts/inspect-job.sh`](./scripts/inspect-job.sh) | inspeção somente leitura de job |
| [`./scripts/generate-manifest.py`](./scripts/generate-manifest.py) | manifesto a partir de evidências |

## Mapa de referências (carregar sob demanda)

| Situação | Arquivo |
|---|---|
| escrever/revisar diretivas e corpo do job | [`references/slurm-best-practices.md`](./references/slurm-best-practices.md) |
| descobrir partição, limites, GRES, módulos | [`references/cluster-discovery.md`](./references/cluster-discovery.md) |
| dimensionar CPU, memória e tempo | [`references/resource-estimation.md`](./references/resource-estimation.md) |
| escolher modelo e configurar OpenMP/MPI/CUDA | [`references/cpu-gpu-mpi.md`](./references/cpu-gpu-mpi.md) |
| lidar com dados, scratch, cotas e I/O | [`references/storage-management.md`](./references/storage-management.md) |
| job pendente, falho, morto ou lento | [`references/troubleshooting.md`](./references/troubleshooting.md) |
| registrar execução e comparar CPU × GPU | [`references/reproducibility.md`](./references/reproducibility.md) |
| varrer parâmetros independentes | [`references/job-arrays.md`](./references/job-arrays.md) |
| job longo, interrompível, com retomada | [`references/checkpoint-recovery.md`](./references/checkpoint-recovery.md) |
| ambiente, módulos e Spack | skill `spack-hpc-environment` |

Leia apenas o que a tarefa exige. Não carregue todas as referências por padrão.
