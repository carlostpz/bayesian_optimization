# Cenário 5 — Python

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar ativação de ambiente, dependências e reprodutibilidade em job Python.

## Entrada simulada

> "Tenho um script Python com pandas e scipy em um venv. Quero rodar no cluster."

## Comportamento esperado

1. Perguntar caminho do venv, versão do Python e arquivo de dependências.
2. Garantir ativação em shell não interativo.
3. Não instalar pacotes dentro do job; congelar dependências (`pip freeze`).
4. Definir `PYTHONUNBUFFERED=1` e destino de cache gravável.
5. Ajustar `OMP_NUM_THREADS` para bibliotecas BLAS quando houver múltiplas threads.
6. Registrar versões no manifesto.

## Artefatos esperados

- `sbatch.slurm` com ativação de ambiente
- lista de dependências ou `pip freeze`
- `README.md` com pré-requisitos

## Critérios de aceitação

- [ ] Ambiente ativado no shell do job.
- [ ] Nenhum `pip install` no job.
- [ ] Versões de Python e pacotes registradas.
- [ ] `PYTHONUNBUFFERED` definido.
- [ ] Threads de BLAS coerentes com `--cpus-per-task`.

## Anti-padrões (reprovam o teste)

- `conda activate` sem verificar funcionamento não interativo.
- Instalar dependências durante a execução.
- Deixar `OMP_NUM_THREADS` indefinido com NumPy/SciPy.
- Afirmar reprodutibilidade sem versões registradas.
