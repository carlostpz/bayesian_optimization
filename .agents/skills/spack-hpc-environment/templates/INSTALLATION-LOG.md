# INSTALLATION-LOG — <projeto>

Registro cronológico das operações que **alteraram estado**, com a aprovação
correspondente. Leitura de diagnóstico não precisa entrar aqui (vai para
`CLUSTER-INVENTORY.md`).

## Modelo de entrada

```markdown
## <AAAA-MM-DD HH:MM> — <título curto>

- Gate: <A1 | A2 | A3 | A4 | A5>
- Aprovação: <APROVADO | CONDICIONAL: <condição> | NEGADO> em <data>
- Escopo aprovado: <pacotes, diretórios, arquivos>
- Comando(s):

```bash
<comando exato>
```

- Resultado: <exit code, resumo, caminho do log>
- Alterações em disco: <arquivos criados/modificados/removidos>
- Imprevistos: <erros, mensagens, desvios>
- Ação seguinte: <...>
```

## Histórico

### <AAAA-MM-DD HH:MM> — inventário inicial (sem alteração de estado)

- Gate: —
- Comandos: `inspect-hpc.sh`, `inspect-spack.sh`
- Resultado: `CLUSTER-INVENTORY.md` preenchido
- Observação: nenhuma escrita fora de arquivos de documentação.

### <AAAA-MM-DD HH:MM> — criação do manifesto do ambiente

- Gate: A2
- Aprovação: <...>
- Escopo: `<env>/spack.yaml`
- Comando:

```bash
<spack env create -d ./env>
```

- Resultado: <...>
- Alterações: <...>

### <AAAA-MM-DD HH:MM> — concretização

- Gate: A2
- Aprovação: <...>
- Comando:

```bash
spack -e ./<env> concretize
```

- Resultado: `<n>` raízes, `<m>` externos, lock gerado
- Conflitos: <nenhum / descrição>
- Observação: executado no nó de login; **não** em nó de cálculo.

### <AAAA-MM-DD HH:MM> — instalação

- Gate: A3
- Aprovação: <...>
- Escopo: <pacotes>, árvore `<install_tree>`
- Comando:

```bash
spack -e ./<env> install --only-concrete
```

- Resultado: <...>
- Espaço consumido: <...>
- Imprevistos: <...>

### <AAAA-MM-DD HH:MM> — validação operacional

- Gate: A4
- Aprovação: <...>
- Comando:

```bash
bash <skill>/scripts/validate-environment.sh ./<env> --log logs/validate.log
```

- Resultado: <aprovado/reprovado/pendente>
- Evidência: `VALIDATION-REPORT.md`

## Erros e soluções

| Data | Sintoma | Causa | Solução | Arquivo afetado |
|---|---|---|---|---|
| <...> | <...> | <...> | <...> | <...> |

## Aprovações

| Gate | Data | Escopo | Decisão | Registrado por |
|---|---|---|---|---|
| A1 | <...> | <...> | <...> | <...> |
