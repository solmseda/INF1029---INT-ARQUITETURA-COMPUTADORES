/*
 * Nome: Sol Castilho Araújo de Moraes Sêda
 * Matricula: 2511704
 *
 * Implementação do Trabalho 2 de Introdução a Arquitetura de Computadores
*/

#include <cuda_runtime.h>

#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>

#include "comum.h"
#include "gpu.h"

/**
 * @brief Verifica o retorno de chamadas CUDA e aborta em caso de erro.
 *
 * Código de erro usado:
 * - 16: falha ao alocar memória na GPU
 * - 17: falha ao copiar dados entre host e device
 * - 18: falha na execução ou sincronização de kernel CUDA
 * - 19: pivô nulo ou numericamente instável na versão host
 * - 20: quantidade inválida de threads no host
 * - 21: falha ao alocar estruturas auxiliares das threads do host
 * - 22: falha ao criar thread POSIX no host
 */
static void checkCuda(cudaError_t status, int exitCode, const char *context) {
    if(status != cudaSuccess) {
        fprintf(stderr, "[ERROR] %s: %s\n", context, cudaGetErrorString(status));
        exit(exitCode);
    }
}

/**
 * @brief Estrutura de trabalho da versão multithread no host.
 */
typedef struct {
    data_t *hmA;
    data_t *hvB;
    int nIncognitas;
    int passo;
    int linhaInicial;
    int linhaFinal;
} hostThreadArgs_t;

/**
 * @brief Função inicial da thread POSIX.
 *
 * @param arg ponteiro para hostThreadArgs_t
 * @return sempre NULL
 */
static void *processaLinhasHostThread(void *arg);

/**
 * @brief Atualiza um intervalo de linhas no host.
 *
 * Cada thread recebe um subconjunto de linhas abaixo da linha pivô e
 * aplica a mesma transformação da eliminação de Gauss.
 *
 * @param args argumentos da thread
 */
static void processaLinhasHost(const hostThreadArgs_t &args) {
    const int linhaPivo = args.passo - 1;
    const data_t pivo = matriz(args.hmA, linhaPivo, linhaPivo, args.nIncognitas);

    if(fabsf(pivo) < 1.0e-12f) {
        fprintf(stderr, "[ERROR] Pivô nulo ou muito pequeno na diagonal %d\n", linhaPivo);
        exit(19);
    }

    for(int linha = args.linhaInicial; linha < args.linhaFinal; linha++) {
        const data_t multiplicador =
            matriz(args.hmA, linha, linhaPivo, args.nIncognitas) / pivo;

        for(int coluna = linhaPivo; coluna < args.nIncognitas; coluna++) {
            matriz(args.hmA, linha, coluna, args.nIncognitas) -=
                matriz(args.hmA, linhaPivo, coluna, args.nIncognitas) * multiplicador;
        }

        matriz(args.hmA, linha, linhaPivo, args.nIncognitas) = 0.0f;
        args.hvB[linha] -= args.hvB[linhaPivo] * multiplicador;
    }
}

static void *processaLinhasHostThread(void *arg) {
    processaLinhasHost(*(hostThreadArgs_t *)arg);
    return NULL;
}

/**
 * @brief Kernel CUDA que elimina as linhas abaixo do pivô.
 *
 * Cada thread processa uma linha da matriz. Como todas as linhas usam
 * a mesma linha pivô, cada passo da eliminação é executado por um lançamento
 * de kernel distinto.
 *
 * @param dmA matriz A no device
 * @param dvB vetor B no device
 * @param nIncognitas dimensão do sistema
 * @param passo passo atual da eliminação
 */
__global__ void eliminaPassoKernel(data_t *dmA, data_t *dvB, int nIncognitas, int passo) {
    const int linhaPivo = passo - 1;
    const data_t pivo = matriz(dmA, linhaPivo, linhaPivo, nIncognitas);
    const int primeiraLinha = passo + blockIdx.x * blockDim.x + threadIdx.x;
    const int incremento = blockDim.x * gridDim.x;

    if(fabsf(pivo) < 1.0e-12f) {
        return;
    }

    for(int linha = primeiraLinha; linha < nIncognitas; linha += incremento) {
        const data_t multiplicador = matriz(dmA, linha, linhaPivo, nIncognitas) / pivo;

        for(int coluna = linhaPivo; coluna < nIncognitas; coluna++) {
            matriz(dmA, linha, coluna, nIncognitas) -=
                matriz(dmA, linhaPivo, coluna, nIncognitas) * multiplicador;
        }

        matriz(dmA, linha, linhaPivo, nIncognitas) = 0.0f;
        dvB[linha] -= dvB[linhaPivo] * multiplicador;
    }
}

/**
 * @brief Executa a eliminação Gaussiana com threads no host.
 *
 * O trabalho de cada passo é dividido por faixas de linhas independentes.
 * Cada thread atualiza um conjunto de linhas abaixo da diagonal principal.
 *
 * @param hmA matriz A
 * @param hvB vetor B
 * @param nIncognitas dimensão do sistema
 */
void processaVetoresThread(data_t *hmA, data_t *hvB, int nIncognitas) {
    if(nThreads <= 0) {
        fprintf(stderr, "[ERROR] Número inválido de threads no host: %d\n", nThreads);
        exit(20);
    }

    for(int passo = 1; passo < nIncognitas; passo++) {
        const int linhasRestantes = nIncognitas - passo;
        if(linhasRestantes <= 0) {
            break;
        }

        const int totalThreads = menor(nThreads, linhasRestantes);
        const int linhasPorThread = (linhasRestantes + totalThreads - 1) / totalThreads;
        pthread_t *workers = (pthread_t *)malloc(sizeof(pthread_t) * totalThreads);
        hostThreadArgs_t *args = (hostThreadArgs_t *)malloc(sizeof(hostThreadArgs_t) * totalThreads);
        int threadsCriadas = 0;

        if(workers == NULL || args == NULL) {
            fprintf(stderr, "[ERROR] Não foi possível alocar memória para as threads do host\n");
            free(workers);
            free(args);
            exit(21);
        }

        for(int threadId = 0; threadId < totalThreads; threadId++) {
            const int linhaInicial = passo + threadId * linhasPorThread;
            const int linhaFinal = menor(passo + (threadId + 1) * linhasPorThread, nIncognitas);

            if(linhaInicial >= linhaFinal) {
                continue;
            }

            args[threadsCriadas].hmA = hmA;
            args[threadsCriadas].hvB = hvB;
            args[threadsCriadas].nIncognitas = nIncognitas;
            args[threadsCriadas].passo = passo;
            args[threadsCriadas].linhaInicial = linhaInicial;
            args[threadsCriadas].linhaFinal = linhaFinal;

            if(pthread_create(&workers[threadsCriadas], NULL, processaLinhasHostThread, &args[threadsCriadas]) != 0) {
                fprintf(stderr, "[ERROR] Não foi possível criar a thread %d do host\n", threadId);
                for(int i = 0; i < threadsCriadas; i++) {
                    pthread_join(workers[i], NULL);
                }
                free(workers);
                free(args);
                exit(22);
            }

            threadsCriadas++;
        }

        for(int threadId = 0; threadId < threadsCriadas; threadId++) {
            pthread_join(workers[threadId], NULL);
        }

        free(workers);
    }
    free(args);
}

/**
 * @brief Executa a eliminação Gaussiana usando CUDA.
 *
 * A matriz A e o vetor B são copiados para a GPU. Para cada passo da eliminação,
 * um kernel atualiza todas as linhas abaixo da linha pivô. Ao final, os dados
 * transformados são copiados de volta para o host.
 *
 * @param hmA matriz A
 * @param hvB vetor B
 * @param nIncognitas dimensão do sistema
 */
void processaVetoresGPU(data_t *hmA, data_t *hvB, int nIncognitas) {
    data_t *dmA = NULL;
    data_t *dvB = NULL;

    const size_t bytesMatriz = sizeof(data_t) * nIncognitas * nIncognitas;
    const size_t bytesVetor = sizeof(data_t) * nIncognitas;

    checkCuda(cudaMalloc((void **)&dmA, bytesMatriz), 16, "cudaMalloc matriz A");
    checkCuda(cudaMalloc((void **)&dvB, bytesVetor), 16, "cudaMalloc vetor B");

    checkCuda(cudaMemcpy(dmA, hmA, bytesMatriz, cudaMemcpyHostToDevice), 17, "cudaMemcpy H2D matriz A");
    checkCuda(cudaMemcpy(dvB, hvB, bytesVetor, cudaMemcpyHostToDevice), 17, "cudaMemcpy H2D vetor B");

    for(int passo = 1; passo < nIncognitas; passo++) {
        const int linhasRestantes = nIncognitas - passo;
        if(linhasRestantes <= 0) {
            break;
        }

        int blocos = (linhasRestantes + threadsPerBlock - 1) / threadsPerBlock;
        if(blocksPerGrid > 0) {
            blocos = menor(blocos, blocksPerGrid);
        }
        if(blocos <= 0) {
            blocos = 1;
        }

        eliminaPassoKernel<<<blocos, threadsPerBlock>>>(dmA, dvB, nIncognitas, passo);
        checkCuda(cudaGetLastError(), 18, "lançamento do kernel eliminaPassoKernel");
        checkCuda(cudaDeviceSynchronize(), 18, "sincronização do kernel eliminaPassoKernel");
    }

    checkCuda(cudaMemcpy(hmA, dmA, bytesMatriz, cudaMemcpyDeviceToHost), 17, "cudaMemcpy D2H matriz A");
    checkCuda(cudaMemcpy(hvB, dvB, bytesVetor, cudaMemcpyDeviceToHost), 17, "cudaMemcpy D2H vetor B");

    checkCuda(cudaFree(dmA), 18, "cudaFree matriz A");
    checkCuda(cudaFree(dvB), 18, "cudaFree vetor B");
}
