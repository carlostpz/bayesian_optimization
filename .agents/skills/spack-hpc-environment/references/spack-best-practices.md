# Boas práticas de Spack para ambientes de projeto

Referência carregada pelas fases F4–F5 do `SKILL.md`. Comandos verificados na
instalação de referência: **Spack 0.23.1**. Em outra versão, confirme com
`spack <subcomando> --help` antes de documentar.

## 1. Declarativo primeiro

O ambiente é descrito por `spack.yaml`; o `spack.lock` registra a decisão. Scripts
imperativos (`spack install pkg@x`) são aceitáveis para explorar, não para entregar.

Motivos:

- o manifesto é revisável em code review;
- o lock reproduz a mesma concretização;
- a view é reconstruível;
- outro agente entende a intenção sem arqueologia de shell history.

## 2. Fixe versões

Toda spec de ambiente deve ter versão explícita:

```yaml
specs:
- cmake@3.27.9
- ninja@1.11.1
- openblas@0.3.26 threads=openmp
- cuda@12.4.1
```

Specs sem versão mudam de significado quando o repositório é atualizado, e o
resultado deixa de ser comparável. Exceção justificada: protótipo descartável.

## 3. Uma única fonte de verdade por assunto

- Externos: **somente** no `spack.yaml` do ambiente (ou em `packages.yaml` do escopo
  do projeto). Nunca duplicar em dois arquivos — a divergência produz
  `Cannot satisfy 'pkg@versao'`.
- Árvore de instalação: na configuração do usuário (`~/.spack/config.yaml`) ou no
  escopo do projeto, nunca hardcoded em `$spack/opt/spack` institucional.
- Variáveis de ambiente derivadas (ex.: prefixo do CUDA externo): em um script único
  (`scripts/env-common.sh`), carregado por build e por jobs.

## 4. Concretizar no nó de login, consumir o lock nos jobs

Verificado no cluster de referência: em nó de cálculo, `spack spec` e
`spack concretize` tentam bootstrap do concretizador (clingo/camelot) e rede, e
travam indefinidamente. Consequências práticas:

| Contexto | Permitido | Proibido |
|---|---|---|
| Nó de login | `concretize`, `install`, `spec`, `info`, `list`, `find` | compilar benchmark, submeter carga pesada |
| Nó de cálculo (job) | `spack env activate`, `spack -e <env> find`, `spack load` | `spack spec`, `spack concretize`, `spack install`, `spack external find --all` |

Nos jobs, o que importa é a view já materializada e o prefixo dos externos lido do
`spack.lock`. Nada de resolução de dependências em runtime de job.

## 5. Externos: reutilizar antes de compilar

Declare externo com versão **e** prefixo reais:

```yaml
packages:
  cuda:
    externals:
    - spec: cuda@12.4.1
      prefix: /caminho/institucional/cuda-12.4.1-<hash>
    buildable: false
```

`buildable: false` impede que o Spack tente compilar o que a instituição já fornece.
Confirme o prefixo real no inventário do sistema e no próprio lock:

```bash
spack -e ./<env> config get packages    # mostra o que foi declarado
spack -e ./<env> find                    # mostra [e] cuda@<versao>
```

Atenção: `spack -e <env> find --format ...` lista apenas o que está instalado e
**omite externos** (verificado em 0.23.1). Para o prefixo do externo, use
`spack.lock` (campo `external.path`/`prefix`) ou `config get packages`; `spack find
<nome>` também não retorna externos. `spack location -p <pkg>` aponta para o
`package.py`, não para a instalação.

Checklist de externo:

1. versão observada coincide com `spec:`;
2. `prefix:` existe e é legível;
3. binário crítico funciona (ex.: `<prefix>/bin/nvcc --version`);
4. `buildable: false` justificado no manifesto;
5. compatibilidade com driver/hardware documentada (`references/mpi-openmp-cuda.md`).

## 6. View: o que entra e o que não entra

`view: true` cria `./.spack-env/view/` com `bin/`, `include/`, `lib/` dos pacotes do
ambiente. **Externos não entram na view.** Portanto:

- `cmake`, `ninja`, `openblas` aparecem na view;
- `cuda` (externo) não aparece; `nvcc` não vai para o `PATH` só por ativar o ambiente;
- o prefixo do externo deve ser exportado explicitamente pelo projeto.

Se a aplicação exige `pkg-config`, inclua `pkg-config` nas specs — não conte com o
do sistema.

## 7. `spack find`: externos não respondem a filtro de nome

`spack find cuda` retorna *No package matches* quando `cuda` é externo. Use a listagem
do ambiente sem filtro:

```bash
spack -e ./hpc-ia find
```

O `[e]` na saída marca externo. Em ambiente por diretório, passe o caminho
(`-e ./hpc-ia` ou absoluto); `-e hpc-ia` só resolve se o ambiente for nomeado/registrado.

## 8. Reuso, reconcretização e build cache

Reuso é o padrão sadio:

```bash
spack -e ./env concretize --reuse      # mantém instalações compatíveis
spack -e ./env install --reuse         # aproveita instalado + buildcache
spack -e ./env install --fresh-roots   # muda raízes; reusa dependências
spack -e ./env install --only-concrete # não reconcretiza implicitamente
```

`spack concretize -f` **descarta decisões** e pode trocar versões/hashes de um
ambiente em uso. Só faça com aprovação (Gate A2/A5) e com o motivo registrado.

Build cache confiável acelera muito, mas exige procedência:

```bash
spack buildcache list
spack buildcache check <spec>
spack buildcache install <spec>
```

Não use cache de origem desconhecida para dependência crítica; registre a decisão.

## 9. Ambientes por diretório

Ambiente por diretório (`spack env create -d ./meu-env`) mantém manifesto, lock e view
junto do projeto, o que facilita Git, revisão e handoff. Ambientes nomeados ficam em
`var/spack/environments` (possivelmente institucional) e não devem ser a escolha
padrão quando o Spack é de terceiros.

## 10. Higiene

- Não commit: `.spack-env/`, `build/`, stage, logs, resultados volumosos.
- Commit: `spack.yaml`, `spack.lock`, scripts, documentação, código.
- `spack gc` remove instalações não referenciadas — **destrutivo**, exige aprovação.
- Antes de atualizar o repositório Spack (`spack repo update`), verifique se o lock
  continua concretizável; congelem o par manifesto+lock por fase do projeto.

## 11. Diagnóstico rápido quando algo falha

| Sintoma | Primeira hipótese | Ação de leitura |
|---|---|---|
| `Cannot satisfy` | externo com versão/prefixo divergente | comparar `spack.yaml` com inventário |
| `spack spec` trava | nó sem rede/bootstrap | executar no login; usar lock |
| pacote ausente na view | é externo | ler `spack.lock` |
| `cblas.h` não encontrado | include dirs não exportados | `find_path` no CMake |
| `nvcc` não encontrado | CUDA externo fora da view | exportar prefixo do lock |
| conflito de variante | duas raízes pedem variantes incompatíveis | `concretizer: unify: true` e revisar specs |
