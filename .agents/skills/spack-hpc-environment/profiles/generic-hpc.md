# Perfil genérico de cluster HPC

Perfil para clusters desconhecidos. **Nada aqui é premissa**: tudo é hipótese até o
inventário confirmar. Use junto com `../SKILL.md` (F2) e `../scripts/inspect-hpc.sh`.

## 1. Nada presumido

Não assuma distribuição Linux, versão do Spack, compilador, scheduler, fabricante de
GPU, sistema de arquivos compartilhado, caminho de instalação nem política de fila.

| Dimensão | Deve ser descoberto | Comando típico |
|---|---|---|
| SO / kernel | distro, versão, glibc | `cat /etc/os-release`, `uname -a` |
| CPU | modelo, núcleos, SMT, ISA | `lscpu` |
| Memória | total, por nó, cgroup | `free -h`, `scontrol show node` |
| GPU | modelo, memória, driver, CC | `nvidia-smi --query-gpu=...` |
| Scheduler | tipo, versão, partições, GRES | `sinfo -N -o ...`, `scontrol show partition` |
| Spack | versão, raiz, repositórios, árvore | `spack --version`, `spack location -r` |
| Compiladores | disponíveis e registrados | `gcc --version`, `spack compiler list` |
| Externos | CUDA, MPI, BLAS, Python institucional | `spack find`, `module avail` |
| Armazenamento | cota, filesystem, espaço | `df -h`, `quota -s` |
| Rede | internet nos nós, proxy, NFS | `curl -sI`, `findmnt -t nfs` |
| Política | aprovação para instalar/submeter | documentação local |

## 2. Perguntas que mudam a arquitetura

1. O Spack é institucional (somente leitura) ou do usuário? Onde está a árvore de
   instalação gravável?
2. Há CUDA/MPI/BLAS institucional que deva ser externo?
3. Os nós de cálculo têm saída para internet (bootstrap/`spack install`)?
4. A view fica em filesystem compartilhado entre login e nós?
5. A política permite compilar/instalar em nó de cálculo ou apenas no login?
6. Existe build cache institucional confiável?
7. Qual o tempo máximo de fila e a política de exclusividade?
8. Existe limite de cota que impeça um stack Python/ML completo?

## 3. Heurísticas de decisão

| Situação observada | Decisão recomendada |
|---|---|
| Pacote já instalado na árvore, versão compatível | reutilizar; fixar a versão no manifesto |
| Biblioteca fornecida pela instituição (CUDA/MPI/BLAS) | externo, `buildable: false` |
| Nós sem internet | concretizar no login; usar lock; nunca `spec`/`install` no job |
| Spack institucional somente leitura | árvore do usuário/projeto; ambiente por diretório |
| Compilador único e antigo (ex.: gcc 8) | validar recursos C++17/CUDA antes de prometer stack moderno |
| GPUs heterogêneas | lista de `CMAKE_CUDA_ARCHITECTURES`; validar por nó |
| Cota apertada | menos variantes, build cache, evitar PyTorch completo |
| Nó compartilhado | resultados indicativos; registrar carga concorrente |

## 4. Sequência mínima no cluster novo

```bash
# 1. inventário (leitura)
bash <skill>/scripts/inspect-hpc.sh  --out cluster-inventory.txt
bash <skill>/scripts/inspect-spack.sh --out spack-inventory.txt

# 2. registrar em CLUSTER-INVENTORY.md (template)

# 3. comparar com o Desired State e montar o plano (Gate A1)

# 4. criar/ajustar spack.yaml; concretizar no login (Gate A2)

# 5. instalar (Gate A3); validar (Gate A4)
```

## 5. Erros de adaptação mais comuns

- Copiar `--gres=gpu:2` de outro cluster sem conferir o formato local.
- Assumir que `spack` está no `PATH` em shell de batch (não está).
- Assumir que a view existe no nó de cálculo (pode não estar no filesystem compartilhado).
- Assumir CUDA em `/usr/local/cuda` (pode ser versão incompatível com o driver).
- Assumir que `spack find <nome>` lista externos (não lista).
- Assumir que o repositório Spack local está atualizado (frequentemente congelado).
- Copiar `install_tree` de outro projeto e escrever em árvore de terceiros.

## 6. O que registrar antes de sair do cluster

Versão do Spack, raiz, árvore gravável, compilador registrado, externos com prefixo,
partições/GRES, tempo máximo, política de instalação, política de compartilhamento e
limitações de rede. Sem isso, o próximo agente repete o inventário.
