# Trabalho 2

Este documento descreve um roteiro prático para:

- gerar matrizes de teste
- compilar e executar o Trabalho 2
- coletar tempos para a versão host multithread e para a versão GPU
- gerar os gráficos necessários para o relatório

## 1. Gerar matrizes para teste

O Trabalho 2 não possui um gerador próprio de dados, mas o formato de entrada é o mesmo do Trabalho 1:

- `Matriz_A.bin`
- `Vetor_B.bin`

Esses arquivos contêm valores `float` em formato binário.

Para gerar os dados, use o gerador do Trabalho 1.

Na raiz da disciplina:

```bash
gcc -Wextra -Wall -o geraDados "Trabalho 1/geraDados.cpp"
```

Depois, dentro da pasta `Trabalho 2`, gere os arquivos para cada tamanho desejado:

```bash
cd "/home/sol/faculdade/INF1029 - INT ARQUITETURA COMPUTADORES/Trabalho 2"
../geraDados 8
../geraDados 16
../geraDados 32
../geraDados 64
../geraDados 128
../geraDados 256
../geraDados 512
../geraDados 1024
```

Observações:

- use sempre tamanhos múltiplos de 8
- para a versão final do trabalho, inclua pelo menos `1024`
- se a máquina permitir, teste também `2048`, `4096` e acima

Cada execução do gerador sobrescreve os arquivos `Matriz_A.bin` e `Vetor_B.bin` no diretório atual.

## 2. Compilar o Trabalho 2

Dentro da pasta `Trabalho 2`:

```bash
make
```

Isso gera o executável:

```bash
./equation
```

## 3. Rodar o código para testar o objetivo do trabalho

O objetivo do Trabalho 2 é comparar:

- a versão host multithread
- a versão GPU

O arquivo `equation_test.cu` já executa automaticamente as duas versões na mesma execução, nesta ordem:

1. `processaVetoresThread`
2. `processaVetoresGPU`

Um exemplo de execução é:

```bash
./equation -m Matriz_A.bin -v Vetor_B.bin -n 1024 -t 4096 -g 256 -T 4
```

Significado dos argumentos:

- `-m`: arquivo binário da matriz A
- `-v`: arquivo binário do vetor B
- `-n`: tamanho do sistema
- `-t`: quantidade de blocos por grid
- `-g`: quantidade de threads por bloco
- `-T`: quantidade de threads no host

### Exemplo de bateria simples

```bash
../geraDados 128
./equation -m Matriz_A.bin -v Vetor_B.bin -n 128 -t 4096 -g 256 -T 4

../geraDados 256
./equation -m Matriz_A.bin -v Vetor_B.bin -n 256 -t 4096 -g 256 -T 4

../geraDados 512
./equation -m Matriz_A.bin -v Vetor_B.bin -n 512 -t 4096 -g 256 -T 4

../geraDados 1024
./equation -m Matriz_A.bin -v Vetor_B.bin -n 1024 -t 4096 -g 256 -T 4
```

## 4. Coleta correta de tempos

O arquivo `tempos.csv` do Trabalho 2 registra dois tempos por execução:

1. tempo da versão host multithread
2. tempo da versão GPU

Esses dois tempos são gravados em sequência no CSV. Portanto, na leitura dos dados:

- o primeiro tempo do par corresponde ao host multithread
- o segundo tempo do par corresponde à GPU

### Recomendação de medição

O enunciado pede relevância estatística de pelo menos 95%. Portanto, para cada tamanho:

- execute várias repetições
- calcule média e desvio padrão
- use a média nos gráficos principais

Uma abordagem simples é repetir de 10 a 30 vezes por tamanho.

### Exemplo com várias repetições

```bash
../geraDados 1024
for i in $(seq 1 10); do
  ./equation -m Matriz_A.bin -v Vetor_B.bin -n 1024 -t 4096 -g 256 -T 4
done
```

Isso mantém a mesma matriz de entrada em todas as repetições, o que facilita uma comparação mais estável.

## 5. Comparações que devem aparecer no relatório

No relatório, compare pelo menos:

- tempo da versão host multithread
- tempo da versão GPU
- speedup da GPU em relação ao host

Fórmula do speedup:

```text
speedup = tempo_host / tempo_gpu
```

Também pode ser interessante testar diferentes valores de `-T`, por exemplo:

- `-T 2`
- `-T 4`
- `-T 8`

Isso ajuda a mostrar o comportamento da versão host antes da comparação final com a GPU.

## 6. Gráficos necessários

Faça pelo menos os seguintes gráficos:

### 6.1. Gráfico de barras com tempos

- eixo X: tamanho `n`
- eixo Y: tempo em milissegundos
- duas barras por tamanho:
  - host multithread
  - GPU

### 6.2. Gráfico de speedup

- eixo X: tamanho `n`
- eixo Y: `tempo_host / tempo_gpu`

Esse gráfico pode ser de barras ou de linha.

### 6.3. Gráfico opcional variando `T`

Para um ou dois tamanhos grandes, pode ser útil medir:

- eixo X: número de threads no host
- eixo Y: tempo

Assim é possível mostrar o efeito de `-T` na versão host.

## 7. Geração dos gráficos no mesmo estilo do Trabalho 1

O processo pode seguir a mesma ideia usada no Trabalho 1:

1. definir a lista de tamanhos usados
2. ler o arquivo `tempos.csv`
3. separar os tempos em pares
4. associar cada par ao tamanho correspondente
5. gerar os gráficos

Neste trabalho, a convenção é:

- primeiro tempo do par = host multithread
- segundo tempo do par = GPU

### Exemplo conceitual

Se o CSV tiver os tempos na ordem:

```text
host(8), gpu(8), host(16), gpu(16), host(32), gpu(32)
```

então os gráficos devem associar:

- `8` ao primeiro par
- `16` ao segundo par
- `32` ao terceiro par

## 8. Roteiro completo recomendado

### 8.1. Compilar o gerador

```bash
gcc -Wextra -Wall -o geraDados "Trabalho 1/geraDados.cpp"
```

### 8.2. Compilar o Trabalho 2

```bash
cd "/home/sol/faculdade/INF1029 - INT ARQUITETURA COMPUTADORES/Trabalho 2"
make
```

### 8.3. Limpar tempos antigos

```bash
rm -f tempos.csv
```

### 8.4. Executar para vários tamanhos

```bash
../geraDados 128
./equation -m Matriz_A.bin -v Vetor_B.bin -n 128 -t 4096 -g 256 -T 4

../geraDados 256
./equation -m Matriz_A.bin -v Vetor_B.bin -n 256 -t 4096 -g 256 -T 4

../geraDados 512
./equation -m Matriz_A.bin -v Vetor_B.bin -n 512 -t 4096 -g 256 -T 4

../geraDados 1024
./equation -m Matriz_A.bin -v Vetor_B.bin -n 1024 -t 4096 -g 256 -T 4
```

### 8.5. Repetir os testes

Repita as execuções várias vezes por tamanho para calcular médias confiáveis.

### 8.6. Gerar os gráficos

Monte pelo menos:

- gráfico de tempos: host multithread x GPU
- gráfico de speedup

## 9. Itens importantes para escrever no relatório

No relatório, documente:

- como os dados foram gerados
- quais tamanhos foram usados
- quantas repetições foram feitas por tamanho
- quais valores de `threadsPerBlock`, `blocksPerGrid` e `nThreads` foram usados
- médias obtidas
- speedup da GPU
- limitações encontradas
- casos em que a GPU compensa ou não compensa

## 10. Resumo do fluxo de trabalho

1. gerar os arquivos binários com o gerador do Trabalho 1
2. compilar o Trabalho 2 com `make`
3. executar o `equation` para vários tamanhos
4. repetir os testes para obter relevância estatística
5. separar os tempos do host e da GPU
6. gerar os gráficos
7. escrever o relatório com análise dos resultados
