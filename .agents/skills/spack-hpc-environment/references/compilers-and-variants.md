# Compiladores, arquitetura e variantes

Referência das fases F3–F5 quando a decisão envolve toolchain.

## 1. Descobrir o que existe (somente leitura)

```bash
spack compiler list                 # compiladores registrados no Spack
spack compiler find /usr/bin        # registra externos encontrados (muda estado do Spack)
spack arch                          # plataforma + arquitetura alvo
gcc --version
which -a gcc g++ gfortran clang nvcc nvc
```

`spack compiler find` altera a configuração do Spack (escopo do usuário). É aceitável,
mas registre no `INSTALLATION-LOG.md` e evite varrer a árvore inteira do sistema.

## 2. Sintaxe de spec

```text
pacote@versao%compilador@versao +variante ~variante_outra variante=valor cflags=... arch=...
```

Exemplos:

```bash
openblas@0.3.26%gcc@8.5.0 threads=openmp
hdf5@1.14.3+hl+fortran+mpi%gcc@8.5.0
py-numpy@1.26%gcc@8.5.0
```

- `+x` ativa, `~x` desativa, `x=valor` define valor.
- Fixar `%gcc@8.5.0` evita que o Spack escolha o compilador "preferido" do repositório.
- Não fixe `arch=` sem necessidade; o padrão vem do `spack arch` do nó de login.
- Não use `-march=native` em binário que circulará entre nós com CPUs diferentes:
  pode gerar *illegal instruction* em outro nó.

## 3. Variantes que importam de verdade

| Pacote | Variante | Efeito |
|---|---|---|
| `openblas` | `threads=openmp` | paralelismo governado por `OMP_NUM_THREADS`; necessário para comparação justa |
| `openblas` | `threads=pthreads` | outro modelo de threads; não misturar com OpenMP na mesma medição |
| `hdf5` | `+hl`, `+fortran`, `+mpi` | APIs de alto nível, bindings Fortran, paralelismo |
| `openmpi`/`mpich` | `+cuda`, `+pmix` | suporte a GPU e integração com Slurm (verifique o launcher local) |
| `py-numpy`/`py-scipy` | `+blas`/`~blas` (conforme pacote), `+lapack` | usar o BLAS do ambiente, não um embutido |
| `py-torch` | `+cuda`, `cuda_arch=86` | compilação para a arquitetura correta |
| `cmake`, `ninja` | `build_type=Release` na aplicação | comparação de desempenho válida |

Regra: variante sem efeito mensurável no objetivo é custo sem benefício. Menos variantes
= menos conflitos de concretização e builds mais rápidos.

## 4. Compilador do Spack × compilador do sistema

- O compilador usado no build vem da spec (`%gcc@8.5.0`), não do `CC` do shell.
- `CC`/`CXX` exportados podem conflitar com o `spack env activate`; prefira deixar o
  Spack resolver e só exportar `nvcc` quando ele é externo.
- Se a aplicação é compilada por CMake fora do Spack (`cmake -S . -B build`), o
  compilador é o do ambiente ativado. Verifique com `which cmake`, `which gcc` e
  `CMAKE_*_COMPILER` no cache.

## 5. GPU: arquitetura e toolkit

| Conceito | Como obter | Erro típico |
|---|---|---|
| compute capability | `nvidia-smi --query-gpu=compute_cap --format=csv` | compilar para `sm_80` em A2 (8.6) e perder desempenho |
| arquitetura alvo no CMake | `-DCMAKE_CUDA_ARCHITECTURES=86` | deixar o default e obter "Failed to detect a default CUDA architecture" |
| driver | `nvidia-smi --query-gpu=driver_version` | usar toolkit mais novo que o driver suporta |
| toolkit | `<cuda_prefix>/bin/nvcc --version` | assumir `/usr/local/cuda` como correto |

Compatibilidade driver × toolkit é uma relação **verificada**, não estimada: consulte a
tabela oficial de release notes do CUDA e registre o par no `CLUSTER-INVENTORY.md`.
No cluster de referência: driver 550.54.14 → até CUDA 12.4; toolkit 12.4.1 adotado;
`/usr/local/cuda-12.9` descartado por exceder o driver.

## 6. Conflitos comuns de concretização

| Mensagem | Causa provável | Correção |
|---|---|---|
| `Cannot satisfy 'pkg@x'` | externo declarado com versão diferente | alinhar `spec:`/`prefix:` |
| variantes incompatíveis entre raízes | `unify: true` com pedidos divergentes | escolher uma configuração e registrar |
| `No compiler configured` | compilador não registrado | `spack compiler find` no login |
| pacote não encontrado | nome errado ou repositório congelado | `spack list`, ler limitação |
| conflito `+mpi`/`~mpi` | dependência puxada com variante oposta | fixar variante nas raízes |

Depois de qualquer mudança de spec: reconcretizar (**login**), revisar o `find`,
registrar no log.
