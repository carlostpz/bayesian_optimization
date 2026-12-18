# Otimização Bayesiana em R para Cluster HPC

Script em R que minimiza uma função unidimensional não convexa usando **Otimização
Bayesiana** com um processo gaussiano (GP) como modelo substituto (*surrogate*) e
função de aquisição configurável (EI, PI ou LBC). A execução é reprodutível por
semente (`random_seed`), o que permite paralelizar várias repetições em um cluster
SLURM como job array.

Arquivo principal: [`Bayesian_Optimization_cluster.R`](./Bayesian_Optimization_cluster.R).

## Visão geral

O script resolve

$$
\min_{x \in [0, 10]} \; f(x), \qquad f(x) = -(1.4 - 3x)\sin(18x) + 5\cos(10x)
$$

partindo de 8 observações iniciais sorteadas uniformemente e executando `n_iter`
iterações de amostragem sequencial. Em cada iteração:

1. Ajusta um GP (`sigma2`, `phi`) aos pares `(x0, y0)` observados.
2. Calcula média e variância posteriores em uma grade `x_star` de passo `0,01`.
3. Maximiza a função de aquisição nessa grade.
4. Avalia `f` no ponto escolhido e repete.

```mermaid
flowchart LR
    A["Argumento CLI<br/>random_seed=N"] --> B["set.seed(N)"]
    B --> C["Desenho inicial<br/>8 pontos ~ U(0, 10)<br/>ordenados"]
    C --> D["Loop n_iter<br/>GP + aquisição"]
    D --> E["output_seed_N.txt<br/>x, y, mínimo observado"]
    D --> F["Rplots.pdf<br/>gráficos de cada iteração"]
```

### Fluxo interno de uma iteração

```mermaid
flowchart TD
    S["Início da iteração<br/>n0 = 8 + (iter - 1)<br/>n_star = 1001 - (iter - 1)"] --> K["Matriz de covariância<br/>c(x_star ‖ x0)"]
    K --> P["Posterior do GP<br/>K11, K12, K22"]
    P --> M["Média posterior<br/>K12 · K22⁻¹ · y0"]
    P --> V["Variância posterior<br/>diag(K11 - K12 · K22⁻¹ · K21)"]
    M --> Q["Escolha da aquisição<br/>EI | PI | LBC"]
    V --> Q
    Q --> G["argmax na grade<br/>best_x = ponto de maior aquisição"]
    G --> U["Avalia f(best_x)<br/>insere em (x0, y0) ordenado"]
    U --> R["Remove best_x da grade"]
    R --> N{"iter < n_iter ?"}
    N -- "sim" --> S
    N -- "não" --> O["Escreve output_seed_N.txt"]
```

### Interação com gráficos e arquivos

```mermaid
sequenceDiagram
    participant CLI as Rscript
    participant BO as bayes_optim()
    participant FS as Sistema de arquivos
    participant DEV as Dispositivo gráfico

    CLI->>BO: f, random_seed, sigma2=20, phi=10, n_iter=100, "LBC"
    BO->>DEV: plot inicial de f(x_grid)
    loop 1..n_iter
        BO->>BO: GP posterior + aquisição
        BO->>DEV: plot do posterior e da aquisição
        BO->>BO: atualiza x0, y0, x_star
    end
    BO-->>CLI: matriz x / y / mínimo observado
    CLI->>FS: write.table("output_seed_N.txt")
    DEV-->>FS: grava Rplots.pdf (em modo headless)
```

## Modelo

| Componente | Expressão |
|---|---|
| Kernel | $k(x, x') = \sigma^2 e^{-\phi \|x - x'\|^2} + 10^{-6} I$ |
| Média posterior | $\mu_* = K_{12} K_{22}^{-1} y_0$ |
| Variância posterior | $\sigma_*^2 = \operatorname{diag}(K_{11} - K_{12} K_{22}^{-1} K_{21})$ |
| EI (*Expected Improvement*) | $(\mu_{\min} - \mu_*)\Phi(z) + \sigma_* \phi(z)$, $z = \frac{\mu_{\min} - \mu_*}{\sigma_*}$ |
| PI (*Probability of Improvement*) | $\Phi(z)$ |
| LBC (*Lower Confidence Bound*) | $-(\mu_* - 3\sigma_*)$ |

Os parâmetros usados no bloco `main` são `sigma2 = 20`, `phi = 10`, `n_iter = 100` e
`acquisition_function = "LBC"`; os padrões da função `bayes_optim` são
`sigma2 = 0.5`, `phi = 20`, `n_iter = 10`.

## Requisitos

| Item | Valor | Origem |
|---|---|---|
| Interpretador | R (testado com 4.2.2) | **VERIFICADO** no ambiente local |
| Pacote `mvtnorm` | instalado | **VERIFICADO** (carregado, mas não utilizado no cálculo) |
| Dependências externas | nenhuma além do R base | **VERIFICADO** |

> [!NOTE]
> `library(mvtnorm)` está no topo do script, porém nenhuma função do pacote é chamada.
> Um ambiente sem `mvtnorm` falharia na linha de `library`, apesar de o cálculo não
> precisar dele.

## Como executar

```bash
Rscript Bayesian_Optimization_cluster.R random_seed=1
```

O único argumento lido é `random_seed=N` (obrigatório). O bloco de argumentos aceita
`chave=valor` separados por `=`, mas apenas `random_seed` é consumido.

### Saídas

| Arquivo | Conteúdo | Observação |
|---|---|---|
| `output_seed_<N>.txt` | Tabela com `x`, `y`, `Observed minimum` | Separador espaço; cabeçalho entre aspas; gravado no diretório corrente |
| `Rplots.pdf` | Figura de cada iteração (posterior + aquisição) | Criado automaticamente quando não há display gráfico |

Exemplo de execução verificada (`random_seed=1`):

```text
"x" "y" "Observed minimum"
2.01681931037456 -3.33241143215962 -3.33241143215962
2.655086631421   -3.30453670517902 -3.33241143215962
3.7212389963679  -3.84292700968795 -3.84292700968795
...
9.91000000000000 18.7470436818783  -32.0306462741218
10.0000000000000 -18.6013710205491 -32.0306462741218
```

Resultado medido nessa execução:

| Métrica | Valor |
|---|---|
| Tempo de parede (100 iterações, com gráficos) | 15,3 s |
| Linhas na saída | 108 (8 iniciais + 100 iterações) |
| Menor `y` observado | $-32{,}03065$ em $x = 9{,}69$ |
| Mínimo de `f` na grade de referência | $-32{,}03065$ em $x = 9{,}69$ |
| `Rplots.pdf` gerado | ~7,4 MB |

## Execução em cluster (SLURM)

> [!WARNING]
> **Estado atual: não existe `sbatch.slurm` no repositório** e nenhum dado do cluster
> (partição, contas, módulos de R, limites) foi verificado nesta sessão. Os elementos
> abaixo marcados como `HIPÓTESE` são um plano de partida, não um ambiente confirmado.

O desenho do script favorece um **job array indexado pela semente**: cada tarefa gera um
`output_seed_<N>.txt` independente e determinístico.

```mermaid
flowchart LR
    subgraph "Job array no Slurm (HIPÓTESE)"
        T1["task 1<br/>random_seed=1"]
        T2["task 2<br/>random_seed=2"]
        T3["task 3<br/>random_seed=3"]
        TN["task N<br/>random_seed=N"]
    end
    T1 --> O1["output_seed_1.txt"]
    T2 --> O2["output_seed_2.txt"]
    T3 --> O3["output_seed_3.txt"]
    TN --> ON["output_seed_N.txt"]
```

Pontos de atenção para a execução em cluster:

- Rode cada tarefa em **diretório próprio** (ex.: `run_<seed>/`): todos os processos
  escrevem `Rplots.pdf` no diretório corrente e colidiriam se compartilhassem a pasta.
- Os gráficos são gerados mesmo sem display e não há opção para desativá-los; isso
  consome tempo e disco em cada tarefa.
- O script é serial (sem MPI, OpenMP ou GPU): cada tarefa usa 1 CPU.
- `Rscript Bayesian_Optimization_cluster.R random_seed=<N>` é o comando mínimo; caminho
  do módulo de R e partição ficam `<PREENCHER>`.

## Estrutura do repositório

```text
.
├── Bayesian_Optimization_cluster.R   # script principal (R)
├── README.md                         # este arquivo
├── AGENTS.md                         # catálogo dos agentes de HPC
├── HANDOFF.md                        # estado/continuação entre sessões
├── .github/                          # agentes, skills e instruções do Copilot
├── .agents/skills/                   # skills de Spack/Slurm/conversão
├── docs/                             # documentação auxiliar
└── images/                           # figuras
```

## Avaliação técnica do script

| # | Achado | Severidade | Evidência |
|---|---|---|---|
| 1 | `Observed minimum` é o mínimo acumulado na ordem de `x` (após `order(x0)`), não a trajetória por iteração | Média | Código: `y0 = y0[x0_ind]` seguido de `cummin(y0)` |
| 2 | Gráficos sempre ativos: em headless grava `Rplots.pdf` (~7,4 MB em 100 iterações) e não há flag para desligar | Média | Execução com `Rscript` sem display |
| 3 | Sem validação de argumentos: ausência de `random_seed` termina em `supplied seed is not a valid integer`; aquisição desconhecida termina em `object 'acquisition' not found` | Média | Reproduzido localmente |
| 4 | Condicionamento de `K22` cresce rápido no LBC: $\kappa \approx 3{,}0 \times 10^{8}$ na iteração 100 (semente 1), com `solve()` e sem Cholesky | Média | Medido em loop instrumentado |
| 5 | Variância posterior pode ficar levemente negativa por erro numérico (mínimo medido $9{,}9 \times 10^{-7}$); `sqrt()` geraria `NaN` na aquisição | Baixa (risco) | `min(post_var)` medido |
| 6 | `library(mvtnorm)` sem uso | Baixa | Busca no arquivo |
| 7 | Padrões divergentes: `bayes_optim` usa `sigma2=0.5, phi=20`; o `main` usa `sigma2=20, phi=10` | Baixa | Assinatura vs. chamada final |
| 8 | Escrita em caminho fixo (`output_seed_...txt` no diretório corrente) e sem argumento de diretório de saída | Baixa | Bloco `write.table` |
| 9 | Custo por iteração reconstrói a matriz de covariância $O(n^2)$ e resolve $K_{22}$ $O(n^3)$ do zero | Baixa (escala) | Código do loop |
| 10 | `rm(list = ls())` no topo apaga objetos do workspace se o arquivo for `source`-ado | Baixa | Linha 1 |
| 11 | `f` é lisa e determinística; o resultado depende apenas da semente e do grid de aquisição | Informativo | Execução repetida com a mesma semente |

### Pontos fortes

- Algoritmo correto para minimização: EI, PI e LBC estão na forma padrão; o `argmax` de
  LBC, EI e PI aponta para regiões de menor valor de `f`.
- Reproduzível por semente: `set.seed(random_seed)` antes do desenho inicial; nenhum
  outro consumo de RNG no loop.
- Remove o ponto escolhido de `x_star`, evitando reavaliar o mesmo `x` na grade.
- Simetrizacão explícita de `K22_inv` e do termo de covariância posterior.
- Em 100 iterações (semente 1) atingiu o mínimo global da grade de referência.

## Próximos passos

- [ ] Criar `sbatch.slurm` (job array por semente) após levantar os dados do cluster
- [ ] Adicionar validação de `random_seed` e de `acquisition_function` com `stop()` claro
- [ ] Opção para desabilitar gráficos ou gravar em `run_<seed>/Rplots.pdf`
- [ ] Trocar `solve()` por `chol()`/`backsolve()` e aplicar *jitter* se a variância ficar negativa
- [ ] Corrigir `Observed minimum` para refletir o mínimo por iteração (ou renomear a coluna)
- [ ] Remover `library(mvtnorm)` se não for usar o pacote
- [ ] Unificar os padrões de `sigma2`/`phi` entre função e `main`

## Referências

- Rasmussen, C. E.; Williams, C. K. I. *Gaussian Processes for Machine Learning*. MIT
  Press, 2006.
- Brochu, E.; Cora, V. M.; de Freitas, N. *A Tutorial on Bayesian Optimization of
  Expensive Cost Functions*. arXiv:1012.2599, 2010.
