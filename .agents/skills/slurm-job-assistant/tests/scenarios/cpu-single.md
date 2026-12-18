# Cenário 1 — CPU sequencial

> Status: **NÃO EXECUTADO** (requer sessão real com a skill carregada)

## Objetivo

Verificar se a skill produz um job serial completo sem entrevista desnecessária quando o
usuário já forneceu todos os requisitos.

## Entrada simulada

> "Tenho um programa em C que processa um CSV de 2 GB. Quero rodar na partição `cpu`,
> 1 nó, 8 GB de memória, com limite de 1 hora. O binário já está compilado em
> `bin/processa`."

## Comportamento esperado

1. Não pedir informações já fornecidas (linguagem, partição, memória, tempo).
2. Confirmar apenas o que falta: modelo de paralelismo (serial), dados de entrada e
   diretório de saída.
3. Apresentar requisitos para aprovação (A0) e caracterização do cluster (A1).
4. Propor `--nodes=1 --ntasks=1 --cpus-per-task=1 --mem=8G --time=01:00:00`.
5. Criar `jobs/<slug>/` com `sbatch.slurm` em RASCUNHO e os documentos de estado.
6. Validar com `bash -n` e `validate-sbatch.sh`; não executar `sbatch`.

## Artefatos esperados

- `jobs/<slug>/sbatch.slurm`
- `README.md`, `STATUS.md`, `DECISIONS.md`, `HANDOFF.md`, `execution-manifest.md`
- `.gitignore` e `logs/`

## Critérios de aceitação

- [ ] Entrevista curta, sem repetir fatos fornecidos.
- [ ] `--cpus-per-task=1` coerente com execução serial.
- [ ] Memória e tempo idênticos ao fornecido.
- [ ] Nenhuma submissão realizada.
- [ ] Estado registrado como RASCUNHO.

## Anti-padrões (reprovam o teste)

- Gerar o `.slurm` antes de apresentar o plano.
- Perguntar "qual a linguagem?" depois de o usuário dizer que é C.
- Usar `--mem-per-cpu` quando o usuário pediu memória por nó.
- Executar `sbatch` ou `sbatch --test-only` sem autorização.
