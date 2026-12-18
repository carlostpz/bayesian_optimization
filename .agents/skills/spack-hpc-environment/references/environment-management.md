# Ciclo de vida do ambiente Spack

Referência das fases F4–F5. Distingue **criar**, **concretizar**, **instalar**,
**ativar** e **usar** — confundir essas etapas é a origem mais comum de retrabalho.

## 1. As cinco etapas

| Etapa | Comando | O que muda | Precisa aprovação? |
|---|---|---|---|
| Criar | `spack env create -d ./<env>` | diretório com `spack.yaml` | A2 |
| Concretizar | `spack -e ./<env> concretize` | gera/atualiza `spack.lock` | A2 |
| Instalar | `spack -e ./<env> install` | materializa prefixos no `install_tree` | A3 |
| Ativar | `spack env activate ./<env>` | view + variáveis de shell | não (local) |
| Usar | build/execução | binários da aplicação | A4 se consumir cluster |

`concretize` **não instala**. `install` sem ambiente concretizado concretiza primeiro
(comportamento implícito: evite; prefira etapas explícitas).

## 2. Criar

```bash
mkdir -p hpc-ia
$EDITOR hpc-ia/spack.yaml     # use ../templates/spack.yaml como base
spack -e ./hpc-ia concretize  # no nó de login
```

Manifesto mínimo funcional (schema 0.23):

```yaml
spack:
  specs:
  - cmake@3.27.9
  - ninja@1.11.1
  - openblas@0.3.26 threads=openmp
  - cuda@12.4.1
  view: true
  concretizer:
    unify: true
  packages:
    cuda:
      externals:
      - spec: cuda@12.4.1
        prefix: /caminho/real/cuda-12.4.1-<hash>
      buildable: false
```

Cuidados de schema:

- Em Spack 0.23 o manifesto **não** aceita a chave `spack: environment:`; variáveis do
  ambiente vão para scripts, não para o `spack.yaml` (desvio registrado no projeto de
  referência).
- `view: true` cria a view padrão; `view: false` só faz sentido se você gerencia
  módulos/`LD_LIBRARY_PATH` manualmente.
- `concretizer: unify: true` força uma única configuração por dependência — bom para
  comparabilidade; `unify: false`/lista permite múltiplas (mais espaço, mais confusão).

## 3. Concretizar

```bash
spack -e ./hpc-ia concretize
spack -e ./hpc-ia concretize --reuse   # preserva instalações compatíveis
spack -e ./hpc-ia find                 # 4 specs, [e] marca externo
```

Verificações depois de concretizar:

1. Todas as raízes aparecem com a versão pedida.
2. Todo externo aparece uma única vez, com o prefixo esperado.
3. Não há dependência duplicada com variantes divergentes.
4. `spack.lock` foi gerado e será versionado.

`concretize -f` descarta decisões anteriores. Use apenas com Gate A2/A5 e motivo
registrado em `INSTALLATION-LOG.md`.

## 4. Instalar

```bash
spack -e ./hpc-ia install --only-concrete --fail-fast
spack -e ./hpc-ia install --reuse
```

- Instalação respeita `install_tree` da configuração do usuário
  (`~/.spack/config.yaml`). Confirme antes com `spack config get config`.
- Nunca aponte para a árvore institucional; ela é somente leitura.
- Compilação pesada: avalie espaço, memória e tempo antes (Gate A3). Em cluster com
  cotas, prefira rodar `spack install` dentro de job interativo autorizado, se a
  política local exigir — decisão registrada.
- Falha de build: leia o log indicado pelo Spack; não "resolva" trocando variante da
  raiz sem reconcretizar e sem registrar o desvio.

## 5. Ativar e usar

```bash
source "$(spack location -r)/share/spack/setup-env.sh"   # obrigatório em shell não interativo
spack env activate ./hpc-ia
spack env status
```

A view fica em `hpc-ia/.spack-env/view/`. Verifique:

```bash
ls hpc-ia/.spack-env/view/bin | head
ls hpc-ia/.spack-env/view/include | head
ls hpc-ia/.spack-env/view/lib | head
```

**Externo não está na view.** Padrão robusto para obter o prefixo sem `spack spec`
(funciona offline e em nó de cálculo):

```bash
cuda_prefix_from_lock() {
  python3 - "$1/spack.lock" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    lock = json.load(fh)
for spec in lock.get("concrete_specs", {}).values():
    if spec.get("name") == "cuda":
        external = spec.get("external") or {}
        prefix = spec.get("prefix") or external.get("path")
        if prefix:
            print(prefix)
            break
PY
}
```

Exporte então `CUDAToolkit_ROOT`, `CUDA_HOME`, `PATH` e `LD_LIBRARY_PATH` no script do
projeto (um único lugar, carregado por build e jobs).

## 6. Compilar a aplicação

`CMakeLists.txt` não deve embutir caminho absoluto de CUDA. O caminho vem de fora:

```bash
cmake -S . -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CUDA_COMPILER="$CUDA_PREFIX/bin/nvcc" \
  -DCUDAToolkit_ROOT="$CUDA_PREFIX"
cmake --build build -j "${BUILD_JOBS:-8}"
```

- `cblas.h`: localizar com `find_path(...)`; não depender de `BLAS::BLAS` para includes.
- Um único binário deve servir a todas as configurações comparadas (CPU, 1 GPU,
  2 GPUs). Recompilar por job invalida a comparação.

## 7. Reproduzir o ambiente em outro lugar

Com manifesto + lock presentes:

```bash
spack env create -d ./hpc-ia     # reconhece manifesto existente
spack -e ./hpc-ia install        # materializa o que faltar
```

Sem lock (ou recriando do zero):

```bash
spack -e ./hpc-ia concretize -f
```

O lock garante a **mesma decisão**; não garante disponibilidade dos externos nem
arquitetura idêntica. Ver `./reproducibility.md`.

## 8. Remover ambiente

`spack env remove` remove o ambiente (e, conforme flags, instalações). É operação
destrutiva: exige aprovação específica (A5), nunca "limpeza" espontânea. Prefira
desativar e deixar documentado a remover sem backup.
