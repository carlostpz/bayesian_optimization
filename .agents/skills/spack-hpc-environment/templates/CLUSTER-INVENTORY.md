# CLUSTER-INVENTORY — <cluster / instituição>

> Coletado em: <AAAA-MM-DD HH:MM> · Nó: <hostname> · Executor: <pessoa/agente>
> Comandos: `inspect-hpc.sh`, `inspect-spack.sh` (somente leitura)
> Estado dinâmico: **reconfirme** antes de reutilizar (fila, versões, externos mudam).

## 1. Sistema

| Item | Valor | Confiança |
|---|---|---|
| Distribuição | <ex.: Rocky Linux 8.9> | CONFIRMADO |
| Kernel | <...> | CONFIRMADO |
| Arquitetura | <x86_64 / aarch64> | CONFIRMADO |
| Hostname do nó de login | <...> | CONFIRMADO |
| NFS/Lustre montado | <...> | <...> |

## 2. CPU e memória

| Item | Valor |
|---|---|
| Modelo | <...> |
| Sockets / núcleos / threads | <...> |
| ISA relevante | <AVX2 / AVX-512 / NEON> |
| NUMA | <...> |
| Memória por nó | <...> |

Implicação: <ex.: não usar `-march=native` entre nós heterogêneos; não há AVX-512>.

## 3. GPU e aceleradores

| Item | Valor |
|---|---|
| Modelo | <...> |
| Quantidade por nó | <...> |
| Memória | <...> |
| Compute capability | <...> |
| Driver | <...> |
| Toolkit disponível | <...> |
| Toolkit descartado | <...> (motivo) |

## 4. Scheduler

| Item | Valor |
|---|---|
| Scheduler / versão | <Slurm 23.11.8> |
| Partições | <cpu, gpu> |
| Nós por partição | <...> |
| GRES | <gpu:2> |
| CPUs/memória por nó | <...> |
| Tempo máximo | <...> |
| Política de compartilhamento | <...> |

## 5. Spack

| Item | Valor |
|---|---|
| Versão | <...> |
| Raiz (`spack location -r`) | <...> |
| Permissão da raiz | <somente leitura / gravável> |
| `install_tree` efetivo | <...> (`spack config get config`) |
| Repositórios | <...> |
| Compiladores registrados | <...> |
| Ambientes existentes | <...> |
| Build cache configurado | <...> |

## 6. Pacotes e externos relevantes

| Pacote | Versão | Prefixo | Papel | Confiança |
|---|---|---|---|---|
| <cuda> | <...> | <...> | toolkit GPU | CONFIRMADO |
| <openblas> | <...> | <...> | BLAS | CONFIRMADO |
| <openmpi> | <...> | <...> | MPI | <...> |

## 7. Armazenamento e rede

| Item | Valor |
|---|---|
| Home | <...> (espaço: <...>) |
| `/tmp` | <...> |
| Cota | <...> |
| Internet no login | <sim/não> |
| Internet nos nós | <sim/não> |
| Proxy | <...> |

## 8. Políticas e restrições

- Instalação de pacotes: <onde é permitido>
- Compilação em nó de cálculo: <permitida/proibida>
- Submissão: <regras>
- Aprovação necessária: <quem>
- Proibições explícitas: <sudo, driver, scheduler, NFS, ...>

## 9. Limitações da coleta

<Itens não verificados, comandos que falharam, horário de pico, informações obtidas
por inferência. Não transforme inferência em fato.>

## 10. Conclusões para o plano

1. <ex.: reutilizar openblas instalado; CUDA externo 12.4.1>
2. <ex.: concretizar apenas no login; nós sem internet>
3. <ex.: partição gpu tem 2 A2, GRES gpu:2>
