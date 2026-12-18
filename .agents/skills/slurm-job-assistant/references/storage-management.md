# Armazenamento, dados e I/O

Job que roda e não grava o resultado é job perdido. Espaço e política de retenção fazem
parte do planejamento, não do improviso.

## 1. Onde cada coisa deve ficar

| Local | Uso | Persistência | Cuidado |
|---|---|---|---|
| `$HOME` | scripts, configuração, resultados curados | backup, cota pequena | I/O intenso degrada e pode estourar cota |
| projeto/`/projetos` | dados compartilhados, resultados finais | conforme política | permissões e cota de grupo |
| scratch (`/scratch`, Lustre, BeeGFS) | dados grandes, temporários, checkpoints | expurgo periódico | não é backup |
| `/tmp` ou `$TMPDIR` do nó | staging local | apagado ao fim do job | capacidade limitada por nó |
| diretório do job | logs, manifesto, resultados curados | versionável | não guardar dado bruto gigante |

Confirme os caminhos reais e as políticas com o perfil do cluster; não presuma nomes.

## 2. Verificar antes de submeter

```bash
df -h "$HOME" "$PWD"
quota -s 2>/dev/null || true
lfs quota -h -u "$USER" /scratch 2>/dev/null || true
```

Checklist:

- [ ] Espaço livre suficiente para saída + temporários + checkpoints.
- [ ] Cota de arquivos (inodes) não está próxima do limite.
- [ ] Diretório de saída existe e é gravável pelo usuário no nó de cálculo.
- [ ] Caminho não depende de montagem ausente em nó de cálculo.

Falha de cota aparece como erro de escrita da aplicação, não como erro do Slurm — e
costuma ser diagnosticada errado.

## 3. Padrões de I/O

- Muitos arquivos pequenos em sistema paralelo são caros; agrupe ou use formatos
  container (HDF5, Parquet, tar).
- Leitura repetida do mesmo dataset: stage para `$TMPDIR` do nó e leia localmente.
- Escrita concorrente no mesmo arquivo por várias tarefas: evite. Use um arquivo por
  tarefa e consolide no final.
- Não escreva log linha a linha em sistema paralelo; bufferize ou escreva no fim.
- Verifique se o sistema de arquivos tem política de *striping*; para arquivos grandes,
  o default pode ser inadequado.

## 4. Organização de resultados

```text
jobs/<slug>/
├── logs/            # stdout/stderr por JobID
├── results/         # resultados curados, pequenos, versionáveis
└── scratch/         # link ou caminho para dados brutos fora do repo
```

Regras:

- Bruto/intermediário vai para scratch; curado vai para o projeto.
- Nomeie com `JobID` ou `array index` para rastreabilidade.
- Registre no manifesto onde cada artefato está.
- Não copie dados brutos gigantes para o repositório Git.

## 5. `.gitignore` sem destruir evidência

Não ignore cegamente `*.out`, `*.csv`, `*.json`, `*.log`. Classifique:

| Classe | Exemplo | Política |
|---|---|---|
| temporário | `*.tmp`, `core.*`, cache | ignorar |
| execução | `logs/*.out`, `logs/*.err` | ignorar por padrão; preservar o que for evidência |
| evidência | log de execução citado no manifesto | preservar ou referenciar por caminho |
| resultado científico | CSV/JSON curado em `results/` | preservar |
| dado sensível | credenciais, dados pessoais | nunca versionar |

O `.gitignore` do job deve ser local à pasta do job. Alterar o `.gitignore` da raiz do
repositório exige aprovação e diff explícito.

## 6. Checkpoint e espaço

- Checkpoint em scratch, cópia final no projeto.
- Estime `tamanho_checkpoint × número_de_checkpoints` e verifique a cota antes.
- Checkpoint órfão de job morto deve ser identificado, não apagado às cegas.
- Expurgo de scratch pode remover resultado não copiado: copie antes do prazo.

## 7. Limpeza

```bash
# dentro do job, no trap de saída
cleanup() { rm -rf "${TMPDIR:-/tmp}/meu-job-${SLURM_JOB_ID:-$$}"; }
trap cleanup EXIT
```

Nunca execute `rm -rf "$SCRATCH"` ou equivalente sem autorização explícita. Limpeza
recursiva em diretório compartilhado é operação destrutiva.

## 8. Permissões e dados sensíveis

- `chmod 700` em diretórios com dados restritos.
- Não escreva tokens, senhas ou chaves em log, manifesto ou script versionado.
- Compartilhamento com grupo: `chmod 750` e `chgrp` conforme política.
- Ao publicar evidência, verifique se o log não contém caminho ou dado pessoal.
