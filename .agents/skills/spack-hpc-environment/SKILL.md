---
name: spack-hpc-environment
description: 'Planejar, construir, validar e documentar ambientes Spack reprodutíveis em clusters HPC. Use quando a tarefa for: especificar ambiente HPC, diagnosticar cluster somente leitura, descobrir pacote/variante no repositório Spack, montar spack.yaml e spack.lock, reutilizar pacotes externos (CUDA/MPI/BLAS institucional), compilar aplicação científica, integrar Spack com Slurm (sbatch/srun), validar instalação, registrar evidências, retomar trabalho por HANDOFF. Gatilhos: Spack, HPC, cluster, Slurm, CUDA, OpenMPI, OpenMP, OpenBLAS, cuBLAS, environment, concretize, spack.lock, módulos, build cache, reprodutibilidade.'
argument-hint: 'Descreva o objetivo científico/computacional, o cluster de destino e o que já existe instalado.'
---

# Spack HPC Environment Manager

Transforma uma necessidade científica em um **ambiente Spack reprodutível, validado e
documentado**, reutilizando o que já existe e sem alterar infraestrutura de terceiros.

A saída não é "um pacote instalado". A saída é um ambiente declarável (`spack.yaml` +
`spack.lock`), um inventário do cluster, evidências de validação e um handoff que outro
agente consegue retomar.

## Quando usar

- O usuário quer preparar um ambiente para simulação, IA/ML, álgebra linear, HDF5,
  MPI, GPU, processamento de dados ou código próprio em cluster HPC.
- É preciso decidir entre **reutilizar** instalações institucionais e **compilar** algo.
- É preciso ligar um ambiente Spack a jobs Slurm.
- Uma sessão anterior deixou pendências e é preciso continuar a partir de `HANDOFF.md`.

Não use para: instalar/reconfigurar Slurm, drivers, NFS, rede ou o Spack institucional.
Isso está fora de escopo por definição (ver `references/security-and-approval.md`).

## Modelo de três estados (obrigatório)

Toda decisão precisa explicitar os três estados. Nunca proponha instalação sem antes
preencher os dois primeiros.

| Estado | Conteúdo | Como obter |
|---|---|---|
| **Desired State** | aplicação, bibliotecas, linguagens, versões, compilador, paralelismo, CPU/GPU, desempenho esperado, reprodutibilidade exigida | entrevista progressiva (Fase 1) |
| **Observed State** | SO, arquitetura, CPUs, memória, GPUs, scheduler, Spack, compiladores, pacotes instalados, externos, build caches, permissões, espaço | inventário somente leitura (Fase 2) |
| **Reconciliation Plan** | o que reutilizar, o que declarar como externo, o que compilar, o que validar, riscos e custos | comparação explícita dos dois acima (Fase 4) |

**Ordem de preferência da reconciliação — não pule etapas:**

1. Reutilizar instalação Spack já presente e compatível (`spack find`).
2. Declarar externo o que a instituição já fornece (CUDA, MPI, BLAS, compilador).
3. Reutilizar build cache confiável (`spack buildcache list/install`).
4. Compilar somente o que falta, com o mínimo de variantes.

Instalação redundante é falha de planejamento, não zelo.

## Fluxo em 7 fases

### F0 — Contexto e limites

1. Leia as regras permanentes do projeto (`AGENTS.md` ou equivalente) e o `HANDOFF.md`,
   se existirem.
2. Identifique o que **não** pode ser tocado: árvore institucional, drivers, scheduler,
   diretórios de terceiros, dados de outros usuários.
3. Confirme se o trabalho é no nó de login (planejar/concretizar) ou em nó de cálculo
   (apenas executar).

Saída: escopo e fora de escopo declarados em uma frase cada.

### F1 — Entrevista progressiva

Comece com **uma** pergunta aberta:

> "O que você pretende desenvolver ou executar neste ambiente HPC? Descreva o projeto,
> o tipo de processamento e, se souber, os pacotes ou bibliotecas necessários."

Depois aprofunde **uma categoria por vez**, apenas o que a resposta anterior não cobriu:

| Categoria | O que descobrir |
|---|---|
| Objetivo | simulação, IA/ML, álgebra linear, imagem, dinâmica molecular, dados, código próprio |
| Linguagem | C, C++, Fortran, Python, Julia, Rust, outra |
| Bibliotecas | BLAS/LAPACK, FFTW, HDF5, PETSc, Trilinos, NumPy/SciPy, PyTorch/TF, Eigen |
| Paralelismo | serial, OpenMP, MPI, CUDA, HIP/ROCm, OpenACC, multi-GPU |
| Escala | 1 nó, poucos nós, fila específica, memória por nó |
| Reprodutibilidade | só o usuário, time, outro cluster, versionado em Git, usado por agentes |
| Restrições | sem internet nos nós, cota de disco, tempo máximo de fila, aprovação exigida |

Regra: o usuário **não precisa saber o nome do pacote**. Traduza necessidade funcional em
dependência técnica e apresente a justificativa. Não faça questionário longo na primeira
mensagem.

Saída: Desired State preenchido; dúvidas remanescentes listadas explicitamente.

### F2 — Inventário somente leitura

Execute inventário antes de qualquer alteração. Use os scripts da skill:

```bash
bash .agents/skills/spack-hpc-environment/scripts/inspect-hpc.sh  > cluster-inventory.txt
bash .agents/skills/spack-hpc-environment/scripts/inspect-spack.sh >> cluster-inventory.txt
```

Investigue, no mínimo: SO e kernel, arquitetura, CPUs/threads, memória, GPUs e driver,
versão e `location -r` do Spack, repositórios, compiladores registrados, externos
detectáveis, ambientes existentes, árvore de instalação, espaço livre, Slurm
(partições, nós, GRES, tempo máximo), NFS, acesso à internet.

Saída: `CLUSTER-INVENTORY.md` (template em `./templates/CLUSTER-INVENTORY.md`).

**Nunca** rode `spack concretize`, `spack install` ou `spack spec` em nó de cálculo:
o concretizador tenta bootstrap/rede e trava. Concretize no nó de login e versione o
`spack.lock`. Este comportamento foi verificado no cluster de referência.

### F3 — Descoberta de pacotes

Para cada candidato, confirme no repositório Spack local (não invente versões nem
variantes):

```bash
spack list <nome>
spack info <nome>            # versões, variantes, dependências
spack location -p <nome>     # diretório do package.py para leitura direta
```

Classifique cada informação como **confirmada** (lida no `package.py`/CLI),
**inferida** (conclusão a partir de dados parciais) ou **não verificada** (pendente).
Compatibilidade inventada é proibida.

Saída: tabela `Pacote | Versão | Variante | Dependências | Disponibilidade | Ação proposta`
(ver `references/package-discovery.md`).

### F4 — Plano de reconciliação e Gate A1/A2

Apresente: objetivo, specs Spack propostas, versões fixadas, variantes, compilador,
externos reutilizados, dependências transitivas, arquitetura alvo, estimativa de esforço
e espaço, riscos, conflitos e alternativas.

Peça **Aprovação 1** (planejamento) antes de criar arquivos e **Aprovação 2**
(preparação/concretização) antes de rodar `spack concretize`.

Saída: `PROJECT-STATUS.md` com Desired/Observed/Plano e decisões.

### F5 — Construção do ambiente e Gate A3

1. Crie o ambiente por diretório com `spack.yaml` (template `./templates/spack.yaml`).
2. Fixe versões; declare externos com `buildable: false` e `prefix` real do inventário.
3. Concretize no nó de login; **versione `spack.yaml` e `spack.lock`**.
4. Peça **Aprovação 3** antes de `spack install`.
5. Instale, ative a view e compile a aplicação.

Regras que evitam retrabalho:

- Externo mal declarado produz `Cannot satisfy '<pkg>@<versao>'`: alinhe `spec:` e
  `prefix:` ao inventário e reconcretize.
- Externo **não entra na view**. Se a aplicação precisa do `nvcc`, resolva o prefixo
  lendo o `spack.lock` (padrão em `references/environment-management.md`), não chamando
  `spack spec`.
- `spack find <nome>` não lista externos. Use `spack -e ./<env> find` sem filtro.
- A árvore de instalação deve vir da configuração do usuário/projeto, nunca de
  `$spack/opt/spack` institucional.

Saída: ambiente concretizado, `INSTALLATION-LOG.md` atualizado, aplicação compilada.

### F6 — Validação e Gate A4

Instalar não é validar. Compile e execute um teste mínimo por tecnologia usada
(C/C++, Fortran, Python, BLAS, MPI, OpenMP, CUDA/HIP, HDF5, framework de ML), com
comando, data, código de retorno e log. Peça **Aprovação 4** antes de submeter
qualquer job que consuma recursos do cluster.

Métricas só valem com metadados: nó, job ID, partição, `CUDA_VISIBLE_DEVICES`,
threads, variantes (ex.: OpenBLAS `threads=openmp`), `nvcc`/toolkit, driver, UUIDs.

Saída: `VALIDATION-REPORT.md` com `APROVADO` / `REPROVADO` / `NÃO EXECUTADO` /
`INCONCLUSIVO`. Ausência de hardware = `PENDENTE`, nunca `PASS`.

### F7 — Encerramento e handoff

Atualize `HANDOFF.md` **antes** de encerrar ou interromper, com os 22 itens e a
classificação de status (`CONCLUÍDO`, `EXECUTADO_NÃO_VALIDADO`, `PLANEJADO`,
`BLOQUEADO`, `PENDENTE`). Registre desvios como `SPEC_DEVIATION-NNN` com causa e
impacto. Ver `references/handoff-protocol.md`.

## Gates de aprovação

| Gate | Quando | O que apresentar |
|---|---|---|
| A1 Planejamento | após F3/F4 | diagnóstico, pacotes, specs, estratégia, riscos, recursos |
| A2 Preparação | antes de concretizar | arquivos a criar/alterar, specs, resultado esperado, conflitos |
| A3 Instalação | antes de `spack install`/build | pacotes, compilador, dependências, prefixos, impactos |
| A4 Validação operacional | antes de submeter jobs | testes, recursos, partições, tempo estimado, custo |
| A5 Mudança de escopo | qualquer ação fora do plano aprovado | o que mudou, por quê, risco, novo custo |

Regras: uma aprovação **não** cobre a etapa seguinte; silêncio **não** é aprovação;
aprovação anterior **não** autoriza operação nova; registre cada aprovação em
`INSTALLATION-LOG.md`. Detalhes e lista de operações proibidas:
`references/security-and-approval.md`.

## Regras duras

1. Diagnóstico é somente leitura; script de diagnóstico não instala nada.
2. Nunca `sudo`; nunca escrever na instalação institucional do Spack.
3. Não alterar driver, CUDA institucional, Slurm, NFS, rede ou contas de terceiros.
4. Não remover pacotes existentes; não sobrescrever configuração sem backup.
5. Instalações isoladas no espaço do usuário/projeto, com árvore declarada.
6. Não concretizar/instalar/especular em nó de cálculo; usar `spack.lock` nos jobs.
7. Em shell não interativo: `source "$(spack location -r)/share/spack/setup-env.sh"`.
8. Fixar versões no `spack.yaml`; versionar `spack.yaml` **e** `spack.lock`.
9. Um único binário para todas as configurações comparadas; não recompilar por job.
10. Não executar benchmark no nó de login/gerenciamento.
11. Sem metadados, o resultado não é evidência.
12. Não declarar `PASS` sem evidência executada; não preencher marcador com suposição.
13. Não alterar a semântica de medição sem atualizar metodologia e resultados.
14. Não adicionar dependência/refatoração fora do escopo aprovado.
15. Registrar desvios; commits apenas quando solicitados.

## Artefatos do projeto

| Arquivo | Papel | Template |
|---|---|---|
| `spack.yaml` | intenção declarativa (specs, externos, view) | `./templates/spack.yaml` |
| `spack.lock` | decisão concretizada (reprodutibilidade) | gerado pelo Spack |
| `CLUSTER-INVENTORY.md` | estado observado da infraestrutura | `./templates/CLUSTER-INVENTORY.md` |
| `PROJECT-STATUS.md` | Desired/Observed/Plano/decisões | `./templates/PROJECT-STATUS.md` |
| `INSTALLATION-LOG.md` | comandos, aprovações, erros, soluções | `./templates/INSTALLATION-LOG.md` |
| `VALIDATION-REPORT.md` | testes e evidências | `./templates/VALIDATION-REPORT.md` |
| `README.md` | como ativar, compilar, executar, reproduzir | `./templates/README.md` |
| `HANDOFF.md` | continuidade entre agentes/sessões | `./templates/HANDOFF.md` |
| `.gitignore` | o que versionar e o que ignorar | `./templates/.gitignore` |

## Referências (carregamento sob demanda)

| Arquivo | Carregar quando |
|---|---|
| `./references/spack-best-practices.md` | decisões de ambiente, view, lock, reuso |
| `./references/package-discovery.md` | escolher pacote, versão, variante |
| `./references/environment-management.md` | criar/concretizar/instalar/ativar/reproduzir |
| `./references/compilers-and-variants.md` | compilador, `%gcc`, `+mpi`, `threads=openmp` |
| `./references/mpi-openmp-cuda.md` | paralelismo, GPU, driver × toolkit, multi-GPU |
| `./references/slurm-integration.md` | `sbatch`/`srun`, partições, GRES, ambiente no job |
| `./references/reproducibility.md` | reconstruir em outro nó/cluster, portabilidade |
| `./references/security-and-approval.md` | gates, operações proibidas, registro |
| `./references/validation-strategies.md` | montar testes e julgar evidência |
| `./references/handoff-protocol.md` | encerrar, interromper, retomar |

## Scripts

Todos são somente leitura por padrão; nenhum instala pacotes.

| Script | Função |
|---|---|
| `./scripts/inspect-hpc.sh` | SO, CPU, memória, GPU, Slurm, NFS, disco |
| `./scripts/inspect-spack.sh` | versão, raiz, repositórios, compiladores, ambientes, externos |
| `./scripts/validate-environment.sh` | smoke tests do ambiente (compilar/executar/linkar) |
| `./scripts/generate-report.sh` | consolida `reports/*.csv` + metadados em Markdown |

## Perfis de infraestrutura

- `./profiles/generic-hpc.md` — nada é presumido; tudo é descoberto.
- `./profiles/escola-de-sagres.md` — fatos verificados do cluster de referência,
  sempre sujeitos a reconfirmação.

## Critérios de conclusão

- [ ] Desired State documentado e confirmado com o usuário.
- [ ] Inventário somente leitura registrado.
- [ ] Cada pacote classificado (existente, externo, a compilar) com justificativa.
- [ ] `spack.yaml` + `spack.lock` presentes e consistentes; versões fixadas.
- [ ] Aprovações A1–A4 registradas com data.
- [ ] Aplicação compila com um único binário.
- [ ] Testes executados e classificados; sem `PASS` sem log.
- [ ] Metadados de execução gravados.
- [ ] `HANDOFF.md` atualizado, com pendências e status.
- [ ] `.gitignore` preserva manifest, lock, scripts e documentação.

## Anti-padrões

- "Vou instalar tudo do zero" sem olhar `spack find` e externos.
- Declarar externo sem confirmar `prefix` e versão reais (gera `Cannot satisfy`).
- Reconcretizar ambiente existente sem aprovação (perde decisões e quebra jobs).
- Esperar `nvcc` no `PATH` só por ativar a view de um externo.
- Rodar `spack spec` dentro de job Slurm.
- Confundir kernel GPU com tempo end-to-end, ou speedup de kernel com speedup real.
- Reportar resultado medido em nó compartilhado como se fosse janela controlada.
- Preencher `HANDOFF.md` com intenção ("pretendo") em vez de estado verificado.
