# Estratégias de validação

Referência da fase F6. Regra central: **instalar não é validar** e **sem evidência não
existe PASS**.

## 1. Pirâmide mínima

| Nível | Pergunta | Custo |
|---|---|---|
| 1. Existência | o pacote está instalado e aparece no ambiente? | trivial |
| 2. Link | a aplicação compila e liga contra as bibliotecas certas? | baixo |
| 3. Execução | o programa roda e produz resultado plausível? | baixo |
| 4. Correção numérica | o resultado bate com referência independente? | médio |
| 5. Desempenho | o tempo/GFLOP/s é coerente com o hardware? | alto (job) |

Não pule do nível 1 para o 5.

## 2. Testes por tecnologia

| Tecnologia | Teste mínimo | Critério de aprovação |
|---|---|---|
| C/C++ | compilar e executar `hello` com o compilador do ambiente | exit 0 e saída esperada |
| Fortran | compilar programa trivial com `gfortran` do ambiente | exit 0 |
| Python | `python -c "import <modulo>; print(<modulo>.__version__)"` | import ok, versão correta |
| BLAS | `sgemm` pequeno comparado a referência calculada no próprio teste | erro relativo dentro da tolerância definida |
| LAPACK | resolver sistema pequeno conhecido | resíduo abaixo da tolerância |
| OpenMP | programa que imprime `omp_get_num_threads()` | número igual ao `OMP_NUM_THREADS` |
| MPI | 2 ranks imprimindo `rank/hostname` | 2 ranks distintos |
| CUDA | kernel trivial + `cudaGetDeviceCount` + `cudaGetErrorString` | dispositivo esperado visível, erro 0 |
| cuBLAS | `cublasSgemm` pequeno contra referência CPU | erro absoluto máximo registrado |
| HDF5 | criar arquivo, escrever e ler de volta | valor idêntico |
| PyTorch | criar tensor, operação em CPU e (se houver) em GPU | sem exceção, dispositivo correto |
| Rede/MPI multi-nó | ping-pong entre 2 nós | latência e conclusão registradas |

Adapte ao objetivo; não instale framework inteiro para um teste que não será usado.

## 3. Evidência: o que conta

Para cada teste registre:

- objetivo, comando exato, ambiente (`spack env activate`, versão do lock);
- data/hora, nó, job ID (quando aplicável);
- código de retorno e trecho relevante da saída;
- arquivo de log ou metadado gerado;
- classificação e observações.

**Não é evidência**: "deve funcionar", saída de outro cluster, resultado de sessão
anterior sem log, memória do agente.

## 4. Classificação

| Status | Significado |
|---|---|
| `APROVADO` | executado, critério objetivo atingido, evidência anexada |
| `REPROVADO` | executado, critério não atingido (com saída de erro) |
| `NÃO EXECUTADO` | planejado e não rodado, com justificativa |
| `INCONCLUSIVO` | executado, mas condições impedem julgamento (ex.: nó compartilhado) |
| `PENDENTE` | bloqueado por hardware, autorização ou janela — **nunca** equivale a PASS |

Ausência de GPU/MDI/rede no momento do teste resulta em `PENDENTE`, não em sucesso por
analogia.

## 5. Tolerância numérica

Defina antes de medir:

- magnitude de referência (norma, tempo, valor escalar);
- tolerância absoluta e relativa aceitáveis para o caso;
- como o erro é calculado (`max|a-b|`, norma relativa).

Sem tolerância declarada, "bateu" é opinião. Para GEMM FP32, registrar o erro absoluto
máximo contra a referência CPU é suficiente para o caso de referência do projeto.

## 6. Validação de desempenho

- mesma `N`, mesma precisão, mesmo binário, mesma política de threads;
- warm-up descartado; mediana reportada;
- kernel e end-to-end separados;
- metadados de GPU (UUID, driver, toolkit) obrigatórios;
- condição do nó (compartilhado/exclusivo) registrada;
- teto teórico só citado após verificar especificação oficial do fabricante.

## 7. Relatório

Use `../templates/VALIDATION-REPORT.md`. Um relatório útil responde, para cada item:
"como sei que funciona?" com comando e saída, não com adjetivos.

## 8. Quando a validação falha

1. Preserve o log original (não edite a saída).
2. Classifique como `REPROVADO` com a mensagem real.
3. Formule hipótese e um teste que a distinga de outra.
4. Corrija a causa (não o sintoma: não remova `set -euo pipefail`).
5. Reexecute o mesmo teste e registre a nova evidência, mantendo o histórico.
6. Se a correção exigir mudança de plano, abra Gate A5.
