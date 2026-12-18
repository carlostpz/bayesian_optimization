# Segurança, escopo e aprovações

Referência obrigatória antes de qualquer operação que altere estado.

## 1. Princípio

O agente tem autonomia ampla para **investigar, medir e propor**. Não tem autonomia
para **alterar** ambiente compartilhado sem autorização explícita e registrada.

Silêncio não é aprovação. Aprovação genérica ("pode seguir") não cobre operação
diferente da apresentada.

## 2. Operações proibidas sem autorização específica

| Categoria | Exemplos |
|---|---|
| Privilégio | `sudo`, `su`, alteração de arquivos de root |
| Instalação institucional | escrever em `/opt/software/spack` ou em árvore de terceiros |
| Drivers / CUDA do sistema | atualizar driver, substituir `/usr/local/cuda*` |
| Scheduler | alterar `slurm.conf`, reiniciar `slurmd`, mudar partições |
| Armazenamento compartilhado | alterar exports NFS, montar/desmontar, mudar permissões |
| Rede | firewall, proxy, DNS, configuração de interface |
| Contas alheias | ler/alterar arquivos de outros usuários |
| Remoção | `spack env remove`, `spack gc`, `rm -rf`, limpeza de cache alheio |
| Configuração global do Spack | `spack config --scope site`, repositório institucional |
| Recurso caro | `sbatch`/`srun` de produção, benchmark longo, `spack install` pesado |

Qualquer item acima exige o Gate correspondente e registro.

## 3. Os cinco gates

### A1 — Planejamento

Apresentar: Desired State, Observed State, specs propostas, externos reutilizados,
alternativas, riscos, recursos e custo estimado. Pedir autorização para **iniciar a
preparação**.

### A2 — Preparação e concretização

Apresentar: arquivos a criar/alterar (com diff quando existirem), specs, resultado
esperado do `concretize`, conflitos previstos, impacto em ambientes já existentes.
Pedir autorização para **gravar manifesto e concretizar**.

### A3 — Instalação e compilação

Apresentar: pacotes, versões, compilador, dependências transitivas, `install_tree`,
espaço estimado, duração estimada, paralelismo de build, riscos. Pedir autorização
para **instalar**.

### A4 — Validação operacional

Apresentar: testes, partições/nós, CPUs/GPUs, tempo máximo, número de jobs, custo
esperado na fila, o que será considerado sucesso. Pedir autorização para **submeter**.

### A5 — Mudança de escopo

Qualquer ação fora do plano aprovado (pacote novo, variante diferente, reconcretização,
troca de externo, remoção) para o trabalho e abre novo gate. Apresentar o que mudou,
por quê, impacto e novo custo.

## 4. Formato de registro

Em `INSTALLATION-LOG.md`:

```markdown
## Aprovação A3 — 2026-12-11 14:20

- Solicitado: instalar cmake@3.27.9, ninja@1.11.1, openblas@0.3.26 na árvore ~/spack
- Escopo: 3 pacotes, 1 externo (cuda), nenhuma alteração institucional
- Estimativa: ~12 min, ~1.5 GB
- Decisão do usuário: APROVADO
- Executor: agente / sessão <id>
```

Se a decisão for negada ou condicional, registre a condição.

## 5. Postura segura por padrão

1. Preferir leitura a escrita; preferir escrita em diretório do projeto.
2. Fazer backup antes de sobrescrever arquivo de configuração existente.
3. Não "consertar" ambiente de outro usuário nem o institucional.
4. Não agregar melhorias não pedidas (refatoração, dependência nova).
5. Em dúvida sobre impacto, pare e pergunte — o custo de perguntar é baixo.
6. Não executar compilação/benchmark pesado em nó de login/gerenciamento.
7. Não submeter jobs em nome de outra pessoa.

## 6. Segredos

Nunca registrar em arquivo versionado, log ou documento:

- senhas, tokens, chaves privadas, credenciais de mirror;
- dados pessoais de terceiros;
- caminhos internos sensíveis quando desnecessários.

`.gitignore` deve cobrir `.env`, chaves e caches locais (ver `../templates/.gitignore`).
Tokens de mirror, quando inevitáveis, ficam em configuração de escopo do usuário fora
do repositório.

## 7. Falha de segurança ou de escopo

Se durante a execução for descoberto que a operação aprovada atingiria algo fora do
escopo (ex.: escrita no install tree institucional), **interrompa**, registre o
`SPEC_DEVIATION` e reabra o gate. Não "ajuste" silenciosamente.

## 8. Checklist antes de qualquer escrita

- [ ] O caminho está dentro do que foi autorizado?
- [ ] Existe backup do que será sobrescrito?
- [ ] O gate correspondente foi aprovado e registrado?
- [ ] A operação é reversível? Se não, a aprovação menciona isso?
- [ ] O comando foi revisado por leitura (não por memória)?
