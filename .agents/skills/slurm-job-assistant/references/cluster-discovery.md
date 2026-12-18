# Descoberta e caracterização do cluster

Separe **conhecimento geral de Slurm** de **fatos deste cluster**. Nada aqui autoriza
alterar configuração do scheduler.

## 1. Inventário somente leitura

Execute a partir do nó de login, registrando a saída em arquivo datado:

```bash
{
  echo "# inventario $(date -Is) host=$(hostname -f)"
  sbatch --version
  sinfo -o "%P %a %l %D %c %m %G %N"
  sinfo --summarize
  sinfo -N -l
  scontrol show partition
  scontrol show node
  scontrol show config
  sacctmgr show associations user="$USER" format=Account,Partition,QOS,MaxJobs,MaxSubmit
  module avail
  df -h
  quota -s 2>/dev/null || true
} > "cluster-inventory-$(date +%Y%m%d).txt" 2>&1
```

Comandos podem ser restritos por política. O que falhar fica como **NÃO VERIFICADO**;
não preencha por analogia com outro cluster.

## 2. Interpretar `sinfo`

```bash
sinfo -o "%P %a %l %D %c %m %G %N"
```

| Campo | Uso |
|---|---|
| `%P` | nome da partição (pode vir com `*` = default) |
| `%a` | disponibilidade (`up`/`down`) |
| `%l` | limite de tempo (`infinite` ou `days-hh:mm:ss`) |
| `%D` | número de nós |
| `%c` | CPUs por nó |
| `%m` | memória por nó (MB) |
| `%G` | GRES (ex.: `gpu:2`) |
| `%N` | lista de nós |

Estados de nó: `idle`, `alloc`, `mix`, `down`, `drain`, `maint`. `mix` significa
parcialmente alocado: o nó pode estar compartilhado, o que afeta medições de desempenho.

`sinfo` é um retrato instantâneo. Antes de concluir qualquer coisa sobre capacidade,
repita em outro horário e confirme com `scontrol show partition`.

## 3. Interpretar `scontrol show partition`

Campos que importam para o job:

- `MaxTime` / `DefaultTime` — limite real de walltime da partição.
- `MaxNodes` / `MinNodes` — faixa permitida.
- `AllowGroups`, `AllowAccounts`, `AllowQos` — quem pode submeter.
- `TRES` / `QoS` — CPUs, memória e GRES máximos por usuário/job.
- `OverSubscribe` — se o nó pode ser compartilhado.

Limite efetivo = menor valor entre partição, QoS e associação do usuário.

## 4. Interpretar `scontrol show node`

| Campo | Leitura |
|---|---|
| `CPUTot` / `CPUAlloc` | CPUs totais e alocadas |
| `Sockets`, `CoresPerSocket`, `ThreadsPerCore` | topologia; SMT dobra threads |
| `RealMemory` | memória utilizável (MB), frequentemente menor que a nominal |
| `CfgTRES` / `AllocTRES` | CPUs, memória e GRES configurados/alocados |
| `Gres` / `GresUsed` | GPUs e uso atual |
| `State` | `IDLE`, `MIXED`, `ALLOCATED`, `DOWN`, `DRAIN` |

`RealMemory` é a referência para `--mem`. Memória nominal do anúncio comercial não é.

## 5. GRES × TRES

- **GRES** = recurso genérico consumível, ex.: `gpu:2`, `gpu:<tipo>:2`, `mps:10`.
- **TRES** = recurso rastreável: `cpu`, `mem`, `gres/gpu`, `node`, `billing`.
- O formato aceito no `#SBATCH` é o do cluster. Confirme com `scontrol show config |
  grep -i gres` e com um `--test-only` autorizado.

## 6. Módulos e software

```bash
module avail
module spider <pacote>
module show <modulo>
```

- `module avail` mostra o que o `modulepath` atual enxerga.
- `module spider` busca em toda a árvore, inclusive o que exige pré-requisito.
- `module show` revela caminhos e variáveis — útil para detectar conflito.
- Registre versões exatas usadas. Não presuma `gcc`, `openmpi` ou `cuda` default.

Para ambientes construídos com Spack, consulte `spack-hpc-environment`.

## 7. Sistemas de arquivos e cotas

```bash
df -h
quota -s
lfs quota -h -u "$USER" /scratch   # Lustre
beegfs-ctl --getquota --uid "$USER" # BeeGFS
```

Identifique: `$HOME`, scratch, diretório de projeto, nó local e `$TMPDIR`. Verifique
política de expurgo. Detalhes em `storage-management.md`.

## 8. Sem acesso ao cluster

Quando não houver SSH autorizado:

1. Peça ao usuário a saída exata dos comandos acima (não um resumo).
2. Aceite arquivos de configuração ou perfis já documentados.
3. Marque cada campo com a origem e a data.
4. Lista explicitamente o que ficou **NÃO VERIFICADO** no `README.md` do job.

Nunca transforme "provavelmente tem GPU" em `--gres=gpu:1` sem confirmação.

## 9. Atualização de perfil

Todo perfil em `profiles/` deve conter:

- nome do cluster e data de atualização;
- comandos e arquivos que originaram cada fato;
- campos desconhecidos e limitações conhecidas;
- distinção entre fato verificado e hipótese.

Ao atualizar: preserve o valor anterior quando a mudança não for confirmada e registre a
data. Perfil desatualizado é melhor que perfil inventado — desde que marcado.

## 10. Proibido nesta fase

`scancel`, `scontrol update`, `sacctmgr add/remove/modify`, `scontrol reconfigure`,
edição de `slurm.conf`, instalação de módulos ou drivers. Descoberta é leitura.
