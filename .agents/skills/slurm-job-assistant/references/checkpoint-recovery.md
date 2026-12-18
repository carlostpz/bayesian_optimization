# Checkpoint e recuperação

Checkpoint só existe se a **aplicação** souber salvar e retomar estado. Não invente
mecanismo que o código não tem.

## 1. Primeiro: a aplicação suporta?

Pergunte e verifique:

- Há flag de checkpoint (`--checkpoint`, `--restart`, `--resume`)?
- O formato é documentado e versionado?
- Retomar produz resultado idêntico a uma execução contínua?
- Quanto tempo leva para salvar (impacto no walltime)?

Se a resposta for não, registre a limitação e use uma das alternativas da seção 6.

## 2. Sinal do Slurm antes do limite

```bash
#SBATCH --signal=B:TERM@300     # avisa 300 s antes do fim do walltime
#SBATCH --open-mode=append
```

`B:` envia o sinal ao shell do batch (não apenas ao processo `srun`). Sem `B:`, o sinal
pode não chegar ao script que controla o checkpoint.

```bash
set -Eeuo pipefail

CHECKPOINT="scratch/checkpoint-${SLURM_JOB_ID}.bin"

save_state() {
    echo "SIGTERM recebido em $(date -Is); salvando checkpoint"
    ./programa --save "$CHECKPOINT"
    cp "$CHECKPOINT" "results/checkpoint-final-${SLURM_JOB_ID}.bin" 2>/dev/null || true
}

trap 'save_state; exit 143' TERM
```

- `exit 143` comunica término por SIGTERM; o estado final no `sacct` deve refletir isso.
- Se `srun` estiver na frente, o sinal precisa chegar ao processo da aplicação: teste.
- Não coloque trabalho longo dentro do trap; o tempo de graça é limitado.

## 3. Checkpoint periódico

```bash
INTERVAL=1800   # segundos
while ! ./programa --step; do
    ...
done
```

Ou a aplicação salva a cada N iterações. Requisitos:

- Escrita atômica: gravar em `.tmp` e renomear.
- Checksum ou validação de integridade ao retomar.
- Registro de progresso (iteração, tempo, seed) junto ao estado.
- Um checkpoint corrompido não pode sobrescrever o último válido.

## 4. Retomada idempotente

```bash
if [ -f "$CHECKPOINT" ]; then
    ./programa --resume "$CHECKPOINT"
else
    ./programa --start
fi
```

Regras:

- Retomar deve continuar do ponto salvo, não repetir passos já concluídos.
- Resultados parciais precisam ser mescláveis ou descartáveis.
- Um job reenviado após `NODE_FAIL` não pode duplicar saída.
- Valide o estado retomado com uma execução curta antes de confiar em produção.

## 5. Requeue e preempção

```bash
#SBATCH --requeue
```

- `--requeue` reexecuta o job em falha de nó/preempção, **se** a política permitir.
- O script precisa lidar com diretório de trabalho existente e logs em `append`.
- `--requeue` não protege contra `OUT_OF_MEMORY` nem contra `TIMEOUT`.
- Após requeue, `SLURM_RESTART_COUNT` indica a tentativa; registre no manifesto.

## 6. Quando não há checkpoint

Alternativas legítimas:

| Situação | Alternativa |
|---|---|
| execução longa e divisível | job array com um bloco por tarefa |
| pipeline com etapas | jobs encadeados por `--dependency` |
| algoritmo iterativo | reduzir iterações por job e encadear |
| sem suporte no código | documentar a limitação; não simular checkpoint |

Documente em `README.md`: "a aplicação não suporta checkpoint; jobs interrompidos devem
ser reiniciados do zero".

## 7. Testar o checkpoint

1. Reduza o `--time` de propósito e observe o SIGTERM.
2. Verifique se o checkpoint foi gravado e é válido.
3. Reenvie com o checkpoint e confirme que a execução continua.
4. Compare o resultado retomado com uma execução contínua.

Sem esse teste, o checkpoint é apenas código não verificado — declare como
`EXECUTADO_NÃO_VALIDADO`.

## 8. Onde gravar

- Checkpoint em scratch (grande, temporário).
- Cópia final em projeto quando for evidência.
- Verifique espaço e cota: `tamanho × quantidade`.
- Não dependa de `/tmp` do nó para sobreviver ao job.
