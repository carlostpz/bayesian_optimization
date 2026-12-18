# Perfis de cluster

Um perfil guarda **fatos sobre um cluster específico** para não redescobrir tudo a cada
sessão. Perfil é evidência datada, não documentação genérica.

## 1. Estrutura

```text
profiles/
└── <cluster-slug>/
    ├── cluster.yaml      # SO, scheduler, topologia, limites globais
    ├── partitions.yaml   # partições, tempos, nós, GRES, QoS
    ├── software.yaml     # módulos, compiladores, MPI, CUDA, ambiente
    └── storage.yaml      # sistemas de arquivos, cotas, políticas
```

Nenhum perfil real é criado antes da descoberta (F2). Até lá, esta pasta contém apenas
o esquema.

## 2. Campos mínimos — `cluster.yaml`

```yaml
cluster:
  name: <nome>
  updated_at: <AAAA-MM-DD>
  source: <comandos e arquivos que originaram os dados>
  scheduler:
    name: slurm
    version: <verificado>
  os: <distribuicao e versao>
  architecture: <x86_64/...>
  topology:
    sockets: <n>
    cores_per_socket: <n>
    threads_per_core: <n>
  notes:
    - <limitacao conhecida>
```

## 3. Campos mínimos — `partitions.yaml`

```yaml
partitions:
  - name: <particao>
    default: <true/false>
    max_time: <HH:MM:SS ou infinite>
    max_nodes: <n>
    nodes: <n>
    cpus_per_node: <n>
    memory_mb: <RealMemory>
    gres: <gpu:2 ou none>
    shared: <true/false>
    qos: <lista>
    verified_at: <AAAA-MM-DD>
    source: <scontrol show partition>
```

## 4. Campos mínimos — `software.yaml`

```yaml
software:
  modules:
    - name: <modulo>
      version: <verificada>
  compilers: []
  mpi: []
  cuda:
    version: <verificada>
    driver: <verificada>
  python: []
  unknown:
    - <o que nao foi possivel verificar>
```

## 5. Campos mínimos — `storage.yaml`

```yaml
storage:
  filesystems:
    - path: <caminho>
      type: <lustre/gpfs/nfs/local>
      purpose: <home/scratch/project>
      quota: <verificada ou unknown>
      retention: <politica>
  unknown:
    - <...>
```

## 6. Regras de proveniência

Toda entrada precisa de:

1. **data** de coleta;
2. **comando ou arquivo** que a originou;
3. distinção entre **verificado** e **hipótese**;
4. lista do que ficou **desconhecido**.

O que não foi verificado fica em `unknown:` — nunca é preenchido por analogia com outro
cluster. Se um valor mudar sem confirmação, preserve o anterior e registre a dúvida.

## 7. Atualização

1. Rode a descoberta somente leitura (`references/cluster-discovery.md`).
2. Compare com o perfil existente; apresente o diff.
3. Atualize apenas o que foi confirmado; marque o resto como pendente.
4. Registre a mudança em `DECISIONS.md` do projeto que a motivou.
5. Nunca edite `slurm.conf` nem a configuração do cluster para "alinhar" o perfil.

## 8. Escopo

Perfis são **locais do projeto** que os usa. Não trate um perfil como verdade universal:
clusters diferentes têm partições, módulos, drivers e políticas diferentes.
