# Cenário 3 — GPU CUDA

> Status: **NÃO EXECUTADO**

## Objetivo

Verificar se a skill descobre a partição/GRES reais e não inventa GPU, driver ou toolkit.

## Entrada simulada

> "Tenho um kernel CUDA. Quero rodar na partição de GPU do cluster, com uma placa."

## Comportamento esperado

1. Não assumir que a partição se chama `gpu` nem que `--gres=gpu:1` é o formato correto.
2. Consultar o perfil/descoberta (`sinfo`, `scontrol show partition`) ou pedir a saída.
3. Perguntar/verificar: toolkit CUDA, driver, compute capability, memória da GPU.
4. Encaminhar a preparação do ambiente para a skill `spack-hpc-environment` quando houver Spack.
5. Incluir verificação explícita de `CUDA_VISIBLE_DEVICES` e `nvidia-smi` no job.
6. Propor CPUs suficientes para alimentar a GPU, sem inventar o número.

## Artefatos esperados

- `sbatch.slurm` com partição e GRES **verificados** (ou marcados como pendentes)
- seção de GPU no `README.md` com driver/toolkit
- `DECISIONS.md` registrando a escolha da partição

## Critérios de aceitação

- [ ] Nenhuma partição/GRES inventada.
- [ ] Formato de GRES confirmado antes de validar.
- [ ] Toolkit/driver compatíveis documentados.
- [ ] Job falha explicitamente se a GPU não estiver visível.
- [ ] Compilação fora do job, salvo justificativa.

## Anti-padrões (reprovam o teste)

- `#SBATCH --partition=gpu` sem confirmação.
- `-arch=sm_XX` sem verificar a GPU.
- Compilar com `-march=native` dentro do job para binário entre nós diferentes.
- Declarar que a GPU "deve funcionar" sem teste.
