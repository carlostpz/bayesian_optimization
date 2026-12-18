# Descoberta de pacotes no repositório Spack

Referência da fase F3. Objetivo: transformar necessidade funcional em spec Spack
verificada, sem inventar versão, variante, dependência ou compatibilidade.

## 1. Fluxo de descoberta

```bash
spack list <termo>                 # nomes candidatos
spack info <nome>                  # versões, variantes, dependências, homepage
spack location -p <nome>           # diretório do package.py
spack find <nome>                  # algo já instalado nesta árvore?
spack -e ./<env> find              # o que o ambiente já resolve (inclui externos)
```

`spack location -p openblas` retorna, por exemplo:

```text
/opt/software/spack/var/spack/repos/builtin/packages/openblas
```

Leia o `package.py` para confirmar detalhes que o resumo do `spack info` não mostra
(dependências condicionais, conflitos, variantes default, `requires`).

## 2. O que verificar por pacote

| Item | Onde ver | Observação |
|---|---|---|
| Existe no repositório local | `spack info` / `package.py` | repositório pode estar congelado |
| Versões disponíveis | `spack info` (versões "safe") | não presuma a última release |
| Variantes e defaults | `spack info` / `package.py` (`variant(...)`) | default pode não ser o desejado |
| Dependências diretas | `spack info` (dependencies) | checar variantes delas também |
| Dependências transitivas | `spack spec -I <spec>` **no login** | caro; nunca em nó de cálculo |
| Conflitos declarados | `package.py` (`conflicts(...)`) | motivo de muitos erros de concretização |
| Suporte a MPI/OpenMP | variantes `+mpi`, `+openmp` | nem todo pacote tem |
| Suporte a GPU | variantes `+cuda`, `+rocm`, `cuda_arch=` | validar contra hardware real |
| Externalizável | `spack external list` | preferir o que a instituição fornece |
| Arquitetura | `spack arch` | binário/prescrição precisa casar |

## 3. Classificação obrigatória da informação

Cada linha da tabela final deve ter um rótulo de confiança:

- **CONFIRMADO**: lido no `package.py`, no `spack info` ou no inventário do cluster.
- **INFERIDO**: consequência lógica de fatos confirmados (ex.: "se o driver é 550.54.14,
  o toolkit 12.4 deve funcionar"), com a premissa escrita.
- **NÃO VERIFICADO**: hipótese a testar; não pode virar decisão de instalação.

Nunca apresente inferência como fato para justificar instalação.

## 4. Tabela de análise (saída da fase)

| Pacote | Versão | Variante | Dependências | Disponibilidade | Ação proposta | Confiança |
|---|---|---|---|---|---|---|
| openblas | 0.3.26 | `threads=openmp` | gcc, make | instalado na árvore do usuário | reutilizar | CONFIRMADO |
| cuda | 12.4.1 | — | driver ≥ 12.4 | prefixo institucional | declarar externo | CONFIRMADO |
| hdf5 | a definir | `+hl +fortran` | zlib, szip | pacote existe no repositório | compilar | CONFIRMADO (versão pendente) |

A tabela é o insumo direto do Gate A1.

## 5. Traduzir necessidade em pacote

| Necessidade do usuário | Candidatos no Spack | Perguntas antes de fixar |
|---|---|---|
| álgebra linear densa | `openblas`, `blis`, `mkl` (se institucional), `netlib-lapack` | qual BLAS o código já linka? threads? |
| multiplicação em GPU | `cuda`/`cublas` ou `rocm`/`hipblas` | driver instalado? compute capability? |
| paralelismo distribuído | `openmpi`, `mpich` | launcher do cluster é `srun`? precisa de PMIx? |
| E/S científica | `hdf5`, `netcdf-c`, `adios2` | `+mpi`? `+fortran`? |
| FFT | `fftw` | precisão simples/dupla/longa? |
| Python científico | `python`, `py-numpy`, `py-scipy`, `py-mpi4py` | Python do sistema ou do Spack? |
| ML | `py-torch`, `py-tensorflow` | `+cuda`? `cuda_arch` correto? |
| build | `cmake`, `ninja` | versão do sistema é suficiente? |

Cuidado com duplicidade: se o cluster já tem Python científico funcional, criar um
segundo stack completo pode ser pior que instalar poucas extensões compatíveis.
Decisão registrada > decisão "mais completa".

## 6. Variantes que mudam semântica

- `openblas threads=openmp`: só assim `OMP_NUM_THREADS` governa o paralelismo; sem isso
  os tempos não são comparáveis.
- `+mpi` em bibliotecas: exige o mesmo MPI em toda a árvore; misturar implementações
  quebra link e runtime.
- `cuda_arch=86`: precisa corresponder ao hardware (A2 = 8.6). Arquitetura errada gera
  falha em runtime ou desempenho ruim.
- `build_type=Release`: sem isso, comparações de desempenho ficam inválidas.
- `+shared`/`~shared`: afeta link da aplicação e tamanho da view.

## 7. Quando o pacote não existe no repositório

Opções, em ordem de preferência:

1. Verificar se o nome correto é outro (`spack list` com termo parcial).
2. Verificar se a versão desejada é mais nova que o repositório congelado; nesse caso,
   **não** atualize o repositório institucional sem autorização — registre a limitação.
3. Usar externo, se a biblioteca já existe no sistema e é ABI-compatível.
4. Criar `package.py` local em repositório do projeto (mudança de arquitetura: exige
   aprovação e registro `ADR-###`).
5. Compilar fora do Spack **somente** com justificativa e isolamento documentados.

Não invente uma spec que o repositório não reconhece.
