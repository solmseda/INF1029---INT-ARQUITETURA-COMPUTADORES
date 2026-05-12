#include <immintrin.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "comum.h"

/**
 * @brief Aplica eliminação de Gaussiana para zerar 
 * os elementos abaixo da diagonal principal da matriz A.
 * A atualização de cada linha é vetorizada com AVX, processando
 * oito valores do tipo float por iteração.
 *
 * @param matriz_A          matriz A
 * @param vetor_B           vetor B
 * @param nIncognitas       dimensão do sistema
 */
void processaVetores(data_t *matriz_A, data_t *vetor_B, int nIncognitas) {
    for(int passo = 1; passo < nIncognitas; passo++) {
        const int linhaPivo = passo - 1;
        const data_t pivo = matriz(matriz_A, linhaPivo, linhaPivo, nIncognitas);

        for(int linha = passo; linha < nIncognitas; linha++) {
            const data_t multiplicador = matriz(matriz_A, linha, linhaPivo, nIncognitas) / pivo;
            const __m256 vmultiplicador = _mm256_set1_ps(multiplicador);

            int coluna = linhaPivo;

            for(; coluna + 8 <= nIncognitas; coluna += 8) {
                data_t *linhaAtualPtr = &matriz(matriz_A, linha, coluna, nIncognitas);
                data_t *linhaPivoPtr = &matriz(matriz_A, linhaPivo, coluna, nIncognitas);

                __m256 linhaAtual = _mm256_loadu_ps(linhaAtualPtr);
                const __m256 linhaBase = _mm256_loadu_ps(linhaPivoPtr);

                linhaAtual = _mm256_fnmadd_ps(linhaBase, vmultiplicador, linhaAtual);
                _mm256_storeu_ps(linhaAtualPtr, linhaAtual);
            }

            for(; coluna < nIncognitas; coluna++) {
                matriz(matriz_A, linha, coluna, nIncognitas) -=
                    matriz(matriz_A, linhaPivo, coluna, nIncognitas) * multiplicador;
            }

            matriz(matriz_A, linha, linhaPivo, nIncognitas) = 0.0f;
            vetor_B[linha] -= vetor_B[linhaPivo] * multiplicador;
        }
    }
}