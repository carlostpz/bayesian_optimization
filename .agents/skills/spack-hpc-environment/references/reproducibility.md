# Reprodutibilidade

Referência das fases F4 e F7. Reprodutibilidade é uma promessa graduada, não binária.

## 1. Três níveis — declare qual você entrega

| Nível | Significa | Garantias mínimas |
|---|---|---|
| **R1 — mesma infraestrutura** | reconstruir no mesmo cluster, mesma árvore | `spack.yaml` + `spack.lock` + versão do Spack + externos documentados |
| **R2 — outra infraestrutura institucional** | cluster diferente com Spack e scheduler equivalentes | R1 + mapeamento de externos + arquitetura + compilador + SO |
| **R3 — portabilidade ampla** | outra arquitetura/distribuição | R2 + validação de arquitetura e de binários; frequentemente **não** alcançável |

Nunca prometa R3 quando há externo institucional, driver específico ou binário
compilado para arquitetura nativa.

## 2. O que versionar (e por quê)

| Artefato | Motivo |
|---|---|
| `spack.yaml` | expressa a intenção revisável |
| `spack.lock` | fixa versões, variantes, hashes e dependências |
| versão do Spack | schema e semântica do concretizador mudam entre releases |
| lista de externos com prefixo e versão | lock não garante que o externo exista no outro host |
| `spack arch` / SO / kernel | define compatibilidade binária |
| compilador e versão | muda ABI e desempenho |
| scripts de build e de job | sem eles o binário não é reproduzível |
| metadados de execução | conectam resultado a ambiente |

## 3. O que o lock não garante

- Existência do externo no novo host (CUDA, MPI, BLAS institucional).
- Mesmo driver de GPU.
- Mesma arquitetura (lock inclui `arch`, mas o host pode não suportar).
- Mesmo desempenho (clocks, carga, NUMA, firmware).
- Mesmos resultados numéricos bit a bit (ordem de soma, BLAS, GPU).

Declare essas limitações no `README.md` e no `HANDOFF.md`.

## 4. Reconstrução passo a passo

```bash
# 1. Identidade do ambiente de origem
spack --version
spack arch
spack -e ./hpc-ia find

# 2. No destino, conferir SO/arquitetura/compilador
uname -m; cat /etc/os-release | head -3; spack compiler list

# 3. Recriar a partir de manifesto + lock
spack env create -d ./hpc-ia
spack -e ./hpc-ia install

# 4. Verificar externos e view
spack -e ./hpc-ia find
ls hpc-ia/.spack-env/view/lib | head

# 5. Smoke test
bash .agents/skills/spack-hpc-environment/scripts/validate-environment.sh ./hpc-ia
```

Se o lock não for concretizável no destino (repositório diferente, externo ausente),
**não** apague o lock: registre o conflito, proponha novo `concretize` como mudança de
escopo (A5) e documente o desvio.

## 5. Build cache e mirror

```bash
spack buildcache list                 # binários disponíveis nos mirrors
spack buildcache check <spec>         # precisa ser reconstruído?
spack buildcache install <spec>
spack buildcache push <mirror> <spec>
```

Use cache apenas de origem confiável. Binário de terceiro desconhecido é risco de
integridade — em ambiente institucional, exige aprovação explícita.

## 6. Arquitetura e portabilidade

- Evite `-march=native` em binário que rodará em nós diferentes.
- `CMAKE_CUDA_ARCHITECTURES` deve ser a menor arquitetura necessária, ou uma lista,
  se houver GPUs heterogêneas.
- Bibliotecas compartilhadas da view exigem `LD_LIBRARY_PATH` consistente entre nós;
  o NFS não muda o caminho, mas muda o host.
- Verifique se a view está em filesystem compartilhado entre login e nós de cálculo.
  Se não estiver, o job precisa reconstruí-la/ativá-la localmente.

## 7. Reprodutibilidade da medição (não só do build)

Ambiente reprodutível não garante experimento reprodutível. Fixe também:

- mesmo `N`, precisão e política de threads;
- primeira repetição descartada (warm-up) e mediana reportada;
- um único binário para todas as configurações comparadas;
- mesma definição de métrica (`GFLOP/s = 2*N^3/t/1e9`);
- registro de carga concorrente e compartilhamento do nó;
- kernels e end-to-end reportados separadamente.

Se a metodologia mudar, atualize a especificação **antes** de comparar resultados novos
com antigos.

## 8. Checklist de reprodutibilidade

- [ ] `spack.yaml` e `spack.lock` versionados.
- [ ] Versão do Spack registrada.
- [ ] Externos com versão + prefixo documentados.
- [ ] SO, arquitetura, compilador registrados.
- [ ] Scripts de build e job no repositório.
- [ ] Metadados por execução gravados.
- [ ] Nível R1/R2/R3 declarado com limitações.
- [ ] Procedimento de reconstrução testado ao menos uma vez (ou marcado `PENDENTE`).
