# <Nome do projeto> — ambiente Spack

<Uma frase: o que este ambiente entrega e para quê.>

## Requisitos

- Spack <versão> em `<raiz>`
- Compilador `<gcc@x>` registrado
- Externos: <CUDA, MPI, BLAS> (prefixos no `CLUSTER-INVENTORY.md`)
- Scheduler: <Slurm> com partições <...> e GRES <...>
- <SO/arquitetura, se restringir portabilidade>

## Ativar o ambiente

```bash
source "$(spack location -r)/share/spack/setup-env.sh"
spack env activate ./<env>
spack env status
```

Externos não entram na view. O prefixo é resolvido do `spack.lock` por
`scripts/env-common.sh`; carregue-o em vez de exportar caminhos à mão.

## Compilar

```bash
./scripts/build.sh          # cmake + ninja do ambiente
```

Equivalente manual, se necessário:

```bash
source scripts/env-common.sh
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CUDA_COMPILER="$CUDA_HOME/bin/nvcc" -DCUDAToolkit_ROOT="$CUDAToolkit_ROOT"
cmake --build build -j 8
```

## Executar

<Comandos de execução local, apenas em nó alocado.>

```bash
srun --ntasks=1 --cpus-per-task=8 ./build/<binario> <args>
```

## Submeter jobs

```bash
sbatch <jobs>/<job>.sbatch          # a partir da raiz do projeto
<N> <LISTA> ./scripts/submit-all.sh # se existir matriz
```

Cada job grava `<reports>/<modo>-<jobid>.csv` e
`<reports>/metadata-<modo>-<jobid>.txt`.

## Reprodutibilidade

| Nível | Declaração |
|---|---|
| Mesma infraestrutura | <sim/não> — `spack.yaml` + `spack.lock` versionados |
| Outra infraestrutura | <sim/não> — requer remapear externos |
| Outra arquitetura | <sim/não> — <limitação> |

Reconstrução:

```bash
spack env create -d ./<env>
spack -e ./<env> install
```

O lock fixa a decisão, **não** garante a existência dos externos nem o mesmo driver.

## Estrutura

```text
<env>/spack.yaml      intenção
<env>/spack.lock      concretização
scripts/              ativação, build, jobs
<jobs>/               scripts de submissão
src/                  código
<reports>/            resultados + metadados (não versionado)
```

## Documentação

| Arquivo | Conteúdo |
|---|---|
| `CLUSTER-INVENTORY.md` | estado observado da infraestrutura |
| `PROJECT-STATUS.md` | requisitos, reconciliação, decisões |
| `INSTALLATION-LOG.md` | comandos, aprovações, erros e soluções |
| `VALIDATION-REPORT.md` | testes e evidências |
| `HANDOFF.md` | estado atual e continuidade |

## Limitações conhecidas

- <...>

## Licença

<...>
