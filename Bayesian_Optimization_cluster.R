
# =====================================================================
# Otimizacao Bayesiana em R
# ---------------------------------------------------------------------
# Objetivo: minimizar f(x) em [0, 10] usando um processo gaussiano (GP)
# como modelo substituto e uma funcao de aquisicao (EI, PI ou LBC).
# Execucao: Rscript Bayesian_Optimization_cluster.R random_seed=1
# Saida: output_seed_1.txt (tabela x, y, minimo observado) e Rplots.pdf
# =====================================================================

# Note 1: rm(list = ls()) remove todos os objetos do workspace antes de
# comecar. Em scripts didaticos isso evita que sobras de uma execucao anterior
# interfiram no resultado. Em codigo reutilizavel (source() dentro de outro
# script) a linha apagaria objetos do chamador, por isso ela e comum apenas em
# scripts isolados.
# ls() devolve os nomes dos objetos existentes e rm() apaga os que aparecem
# nessa lista; dentro de rm(...), list = ls() passa essa lista ao argumento list.
rm(list = ls())

# Note 2: library() carrega um pacote para a sessao atual. mvtnorm fornece
# funcoes da distribuicao normal multivariada; neste script ele e carregado
# mas nenhuma funcao do pacote e chamada, logo o calculo nao depende dele.
# (Atencao: em um ambiente sem mvtnorm instalado a linha falha mesmo assim.)
library(mvtnorm)

# Note 3: Definimos a funcao objetivo f(x), que queremos MINIMIZAR no intervalo
# [0, 10]. Ela e uma soma de seno e cosseno: oscila varias vezes e tem varios
# minimos locais (funcao multimodal), o que a torna um bom teste para
# otimizacao global.
# Em R, "x" pode ser um numero ou um vetor: as operacoes sao vetorizadas
# (aplicadas a cada elemento automaticamente), por isso a mesma definicao serve
# para calcular f em um ponto ou em uma grade inteira de pontos.
f = function(x){
  -(1.4 - 3*x)*sin(18*x) + 5*cos(10*x)
}

# Note 4: bayes_optim() implementa a Otimizacao Bayesiana.
# Argumentos:
#   f                    - funcao objetivo a minimizar (passada como funcao)
#   random_seed          - semente do gerador aleatorio (torna a execucao repetivel)
#   sigma2, phi          - hiperparametros do kernel do processo gaussiano
#   n_iter               - numero de iteracoes (avaliacoes adaptativas de f)
#   acquisition_function - "EI", "PI" ou "LBC" (veja as Notes 24 a 27)
# OBS: os padroes aqui (sigma2 = 0.5, phi = 20) diferem dos valores usados na
# chamada final do script (sigma2 = 20, phi = 10).
bayes_optim = function(f,
                       random_seed, 
                       sigma2 = 0.5,
                       phi = 20,
                       n_iter = 10,
                       acquisition_function){
                         
  # Note 5: cov_function() e o kernel (funcao de covariancia) do processo
  # gaussiano. Para dois pontos x e x', a covariancia decai com a distancia ao
  # quadrado: k(x, x') = sigma2 * exp(-phi * (x - x')^2).
  # Intuicao: pontos proximos tendem a ter valores de f parecidos; sigma2
  # controla a amplitude vertical e phi a rapidez do decaimento.
  cov_function = function(x, sigma2, phi){
    # Note 6: "jitter" numerico: somamos um epsilon minusculo a diagonal para
    # que a matriz de covariancia seja estritamente positiva definida e possa
    # ser invertida sem problemas de precisao.
    eps = 10^(-6)
    # Note 7: dist() devolve as distancias entre todos os pares de pontos;
    # as.matrix() converte o resultado em uma matriz n x n. Em seguida exp() e
    # aplicado a cada elemento da matriz de forma vetorizada (veja Note 3).
    D = as.matrix(dist(x, diag = TRUE, upper = TRUE))
    # Note 8: diag(length(x)) cria a matriz identidade do mesmo tamanho; o
    # resultado e a matriz de covariancia (tambem chamada de K).
    ans = sigma2 * exp( - phi * D^2 ) + diag(length(x))*eps
    return(ans)
  }
  
  # Note 9: set.seed() fixa a semente do gerador pseudoaleatorio. Com a mesma
  # semente, runif() produz sempre os mesmos numeros, o que torna a execucao
  # reproduzivel (essencial para comparar experimentos em um cluster).
  # A semente precisa ser um inteiro valido; por isso o script a recebe pela
  # linha de comando (veja Note 37).
  set.seed(random_seed)
  
  # Note 10: x_grid e uma grade densa (passo 0.001) usada apenas para desenhar
  # a curva verdadeira de f no grafico.
  x_grid = seq(0, 10, 0.001)
  plot( y = f(x_grid), x = x_grid, type = "l")
  
  # Note 11: runif(8, min, max) sorteia 8 valores uniformes em [0, 10] e
  # sort() os ordena; essa ordenacao facilita a leitura dos dados e e usada
  # mais adiante ao recalcular a ordem de y0. Esses 8 pontos formam o desenho
  # inicial ("initial design") da otimizacao.
  x0 = sort( runif(8, min = 0,  max = 10) )
  y0 = f(x0)
  points( y = y0, x = x0)
  
  # Note 12: x_star e a grade de candidatos onde a funcao de aquisicao sera
  # maximizada. Passo de 0.01 (1001 pontos) e mais grosseiro que x_grid, o que
  # reduz o custo de calcular o posterior em cada iteracao.
  # Escolher uma grade e uma forma simples de evitar otimizacao continua da
  # aquisicao; o preco e que o proximo ponto fica restrito aos valores da grade.
  x_star = seq(0, 10, 0.01)
  
  # Note 13: par(mfrow = c(2, 1)) divide a janela grafica em 2 linhas e 1
  # coluna: o posterior do GP em cima e a funcao de aquisicao embaixo.
  par(mfrow = c(2,1))
  # Note 14: o loop for percorre as iteracoes da otimizacao bayesiana. A cada
  # volta: (1) ajusta o GP, (2) calcula a aquisicao, (3) escolhe o proximo
  # ponto, (4) avalia f e (5) atualiza os dados.
  for (iter in 1:n_iter){
    
    # Note 15: n0 = numero de pontos ja observados; n_star = tamanho da grade
    # de candidatos (que diminui uma unidade por iteracao, veja Note 31).
    n0 = length(x0)
    n_star = length(x_star)
    
    # Note 16: montamos a matriz de covariancia conjunta de x_star e x0. A
    # matriz e "empilhada" (block matrix) com blocos:
    #   K11 (n_star x n_star) - covariancia entre pontos da grade
    #   K12 (n_star x n0)     - covariancia entre grade e pontos observados
    #   K21 = t(K12)          - transposta de K12
    #   K22 (n0 x n0)         - covariancia entre pontos observados
    # c(x_star, x0) concatena os dois vetores e cov_function() calcula tudo de
    # uma vez; o fatiamento com [ ] extrai cada bloco.
    # O custo cresce com o quadrado do total de pontos e a inversao de K22
    # custa o cubo de n0; por isso o numero de iteracoes deve ser moderado.
    Cov_matrix = cov_function( c(x_star, x0), sigma2 = sigma2, phi = phi )
    K11 = Cov_matrix[1:n_star, 1:n_star]
    K12 = Cov_matrix[1:n_star, (n_star+1):(n0 + n_star)]
    K21 = t(K12)
    K22 = Cov_matrix[(n_star+1):(n0 + n_star), (n_star+1):(n0 + n_star)]
    
    # Note 17: solve(K22) calcula a inversa de K22. Como K22 e simetrica em
    # teoria, mas erros de arredondamento podem quebrar a simetria, a linha
    # seguinte simetriza a inversa: (A + t(A)) / 2.
    # (Uma alternativa mais estavel numericamente seria fatorar com chol().)
    # Quanto mais pontos observados, maior tende a ser o numero de condicao de
    # K22 e maior o cuidado necessario com a precisao da inversa.
    # We need to avoid non-symmetric inverse of K22
    K22_inv = solve(K22)
    K22_inv = (t(K22_inv) + K22_inv)/2
    
    # Note 18: media posterior do GP nos pontos da grade:
    # mu* = K12 %*% K22_inv %*% y0.
    # O operador %*% e o produto matricial (diferente de *, que e elemento a
    # elemento). y0 entra como combinacao linear das covariancias: regioes
    # proximas de pontos observados tendem a reproduzir o valor observado.
    # posterior mean of the GP
    post_mean = K12 %*% K22_inv %*% y0
    
    # Note 19: covariancia posterior:
    # Sigma* = K11 - K12 %*% K22_inv %*% K21.
    # O termo e simetrizado pelo mesmo motivo da Note 17, e post_var guarda a
    # diagonal (a variancia de cada ponto da grade). Em teoria a variancia e
    # nao negativa; numericamente ela pode ficar levemente negativa, o que
    # tornaria sqrt() invalido (NaN).
    # posterior covariance function of the GP
    term = K12 %*% K22_inv %*% K21
    term = (term + t(term))/2
    post_cov = K11 - term
    post_var = diag(post_cov)
   
    # Note 20: graficos da iteracao. type = "n" cria um grafico vazio nos
    # limites dos dados, para receber as camadas seguintes (polygon, lines,
    # points) na ordem desejada.
    plot( y = f(x_grid), x = x_grid, type = "n", main = paste("Iteration", toString(iter) ) )
  
    # Note 21: qnorm() devolve os quantis de uma normal com a media e o desvio
    # da posterior, dando um intervalo de credibilidade de 95% (2,5% e 97,5%).
    qs = qnorm(0.975, mean = post_mean, sd = sqrt(post_var) )
    qi = qnorm(0.025, mean = post_mean, sd = sqrt(post_var) )
    
    # Note 22: polygon() desenha a faixa do intervalo de confianca; rev()
    # inverte a ordem para fechar o poligono (subindo com qs, descendo com qi).
    # lines() desenha a funcao verdadeira e points() os pontos ja observados.
    # Conforme o GP acumula observacoes, a faixa tende a estreitar perto dos
    # pontos visitados e a permanecer larga onde ainda ha incerteza.
    polygon( y = c(qs, rev(qi)), x = c(x_star, rev(x_star) ), 
             col = "cornflowerblue", border = "cornflowerblue")
    lines( y = f(x_grid), x = x_grid)
    points( y = f(x0), x = x0)
  
    # Note 23: min_y e o melhor valor de f observado ate agora. As funcoes de
    # aquisicao abaixo usam min_y como referencia para medir o "ganho
    # esperado" de testar cada ponto candidato.
    min_y = min(y0)
    
    # Note 24: Expected Improvement (EI): combina o ganho esperado em relacao
    # ao melhor valor (termo com pnorm) e o incentivo a explorar regioes
    # incertas (termo com dnorm). z = (min_y - mu*) / sigma* mede quantos
    # desvios-padrao o ponto esta abaixo do melhor valor atual.
    # pnorm() e a funcao de distribuicao acumulada (CDF) e dnorm() e a
    # densidade da normal padrao (N(0, 1)).
    # Expected Improvement as acquisition function
    exploitation = (min_y - post_mean) * pnorm( (min_y - post_mean)/sqrt(post_var) ) 
    exploration = sqrt(post_var)*dnorm( (min_y - post_mean)/sqrt(post_var) )
    EI = exploitation + exploration
    
    # Note 25: Probability of Improvement (PI): probabilidade de o ponto
    # superar o melhor valor observado. E mais "conservadora" que a EI, pois
    # nao premia o tamanho do ganho, apenas a chance de haver ganho.
    # Probability of Improvement as acquisition function
    PI = pnorm( (min_y - post_mean)/sqrt(post_var) ) 
    
    # Note 26: Lower Confidence Bound (LBC): -(mu* - 3*sigma*). O sinal
    # negativo converte a minimizacao em maximizacao, ja que o codigo sempre
    # escolhe o argmax da aquisicao (veja Note 29).
    # LBC as acquisition function
    LBC = -( post_mean - 3 * sqrt(post_var) )
    
    # Note 27: selecao da aquisicao por string. Se o nome nao for nenhum dos
    # tres, a variavel "acquisition" nao e criada e o R lanca
    # "object 'acquisition' not found" na linha do which.max().
    # Selecting acquisition function
    if (acquisition_function == "LBC"){ acquisition = LBC }
    if (acquisition_function == "EI"){ acquisition = EI }
    if (acquisition_function == "PI"){ acquisition = PI }
    
    # Note 28: posterior (linha vermelha) e aquisicao (linha azul) no mesmo
    # par de graficos.
    lines( x = x_star, y = post_mean, col = "red")
    plot( x = x_star, y = acquisition, col = "blue", type = "l" , main = paste("Iteration", toString(iter) ))
    
    
    # Note 29: which.max() devolve o indice do maior valor de um vetor. A
    # aquisicao e maximizada, e nao minimizada, por isso usamos which.max()
    # mesmo querendo minimizar f.
    # find the arg min of the acquisition function
    best_x = x_star[which.max(acquisition)]
    # Note 30: atualizacao dos dados observados. best_x e adicionado a x0 e
    # f(best_x) a y0; order(x0) devolve a permutacao que ordena x0, e a mesma
    # permutacao (x0_ind) e aplicada a y0 para manter os pares (x, y)
    # alinhados. Esse alinhamento importa porque dist() e os produtos
    # matriciais dependem da ordem dos pontos.
    # order() nao ordena o vetor: devolve os indices (a permutacao) que
    # colocariam o vetor em ordem crescente.
    # Add it to the list of reordered observed inputs
    x0 = c(x0, best_x)
    x0_ind = order(x0)
    x0 = x0[x0_ind]
    # Observe y associated with best_x
    y0 = c(y0, f(best_x) )
    y0 = y0[x0_ind]    # ordering y according to x
    # Note 31: remove o ponto escolhido de x_star (indice negativo em R
    # exclui a posicao) para nao reavaliar o mesmo candidato nas proximas
    # iteracoes. which.max() e chamado de novo aqui; poderia ser reaproveitado
    # em uma variavel para evitar o calculo repetido.
    # remove best_x from the grid x_star
    x_star = x_star[-which.max(acquisition)]
    
  }
  
  # Note 32: monta a tabela final: x observado, y observado e a coluna
  # "Observed minimum". Atencao: cummin(y0) e calculado DEPOIS da ordenacao
  # por x (veja Note 30), portanto a coluna e o minimo acumulado na ordem de
  # x, e nao a trajetoria do melhor valor ao longo das iteracoes.
  ans = cbind(x0, y0, cummin(y0))
  colnames(ans) = c("x", "y", "Observed minimum")
  rownames(ans) = NULL
  
  return(ans)
}  

# Note 33: commandArgs(trailingOnly = TRUE) le os argumentos passados depois de
# "Rscript script.R". E o mecanismo padrao para passar parametros a um script
# em R executado na linha de comando (no cluster, cada tarefa recebe o seu).
# Sem argumentos, o vetor fica vazio (character(0)) e nao ha mensagem de uso.
args <- commandArgs(trailingOnly = TRUE)

# Note 34: print() mostra os argumentos recebidos; util para depurar o log do
# job no cluster.
print(args)

# Note 35: parsing simples de "chave=valor". O resultado vai para uma lista
# chamada params, acessada depois com params[["nome"]].
params <- list()

# Note 36: para cada argumento, strsplit() quebra a string no "="; parts[1] e
# o nome e parts[2] e o valor. strsplit() devolve uma lista, por isso [[1]]
# extrai o vetor de partes do primeiro (e unico) elemento.
for (arg in args) {
  parts <- strsplit(arg, "=")[[1]]
  params[[parts[1]]] <- parts[2]
}

# Note 37: as.numeric() converte o valor (que chega como texto) para numero.
# Se random_seed estiver ausente, o resultado e NA e set.seed() falha com
# "supplied seed is not a valid integer". O operador <- atribui o valor a um
# nome (equivalente a =, mas o idioma R prefere <- para atribuicoes).
random_seed <- as.numeric(params[["random_seed"]])

# Note 38: chamada final com os parametros do experimento: sigma2 = 20,
# phi = 10, 100 iteracoes e aquisicao LBC. Alterar estes valores muda o
# resultado; por isso a chamada fica separada da funcao bayes_optim().
output = bayes_optim( f = f,
                      random_seed = random_seed, 
                      sigma2 = 20,
                      phi = 10,
                      n_iter = 100,
                      acquisition_function = "LBC")

# Note 39: write.table() grava a matriz em texto. row.names = FALSE omite a
# coluna de nomes de linha; o separador padrao e um espaco. O nome do arquivo
# inclui a semente, de modo que execucoes diferentes nao se sobrescrevem (elas
# precisam rodar em diretorios distintos apenas por causa do Rplots.pdf, que
# tem nome fixo).
write.table(output, 
            file = paste0( "output_seed_", toString(random_seed), ".txt" ),
            row.names = FALSE)
