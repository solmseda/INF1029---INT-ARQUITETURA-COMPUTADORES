import csv
import math

import matplotlib.pyplot as plt
import numpy as np


ARQUIVO_CSV = "tempos.csv"
PROGRAMA_VETORIAL = "./equation"
PROGRAMA_ESCALAR = "./equation_escalar"
TAMANHO_BLOCO = 4

# Preencha somente os tamanhos, na mesma ordem em que os testes foram executados.
tamanhos = [8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384]


def ler_medidas(nome_arquivo):
    with open(nome_arquivo, "r", encoding="utf-8") as arquivo:
        dados = next(csv.reader(arquivo))

    medidas = []
    for i in range(0, len(dados) - 1, 2):
        programa = dados[i].strip()
        tempo = float(dados[i + 1].strip())
        medidas.append((programa, tempo))

    return medidas


def montar_grupos(tamanhos, medidas):
    grupos = []
    indice_tamanho = 0
    atual = None

    for programa, tempo in medidas:
        if indice_tamanho >= len(tamanhos):
            break

        if atual is None:
            atual = {"n": tamanhos[indice_tamanho], "vetorial": None, "escalar": None}

        if programa == PROGRAMA_VETORIAL:
            if atual["vetorial"] is not None:
                grupos.append(atual)
                indice_tamanho += 1
                if indice_tamanho >= len(tamanhos):
                    atual = None
                    break
                atual = {"n": tamanhos[indice_tamanho], "vetorial": tempo, "escalar": None}
            else:
                atual["vetorial"] = tempo

        elif programa == PROGRAMA_ESCALAR:
            if atual["escalar"] is not None:
                grupos.append(atual)
                indice_tamanho += 1
                if indice_tamanho >= len(tamanhos):
                    atual = None
                    break
                atual = {"n": tamanhos[indice_tamanho], "vetorial": None, "escalar": tempo}
            else:
                atual["escalar"] = tempo

            if atual["vetorial"] is not None:
                grupos.append(atual)
                indice_tamanho += 1
                atual = None

    if atual is not None and indice_tamanho < len(tamanhos):
        grupos.append(atual)

    return grupos


def gerar_grafico(grupos, indice_bloco):
    posicoes = np.arange(len(grupos))
    largura = 0.35

    pos_vetorial = []
    val_vetorial = []
    pos_escalar = []
    val_escalar = []

    for indice, grupo in enumerate(grupos):
        tem_vetorial = grupo["vetorial"] is not None
        tem_escalar = grupo["escalar"] is not None

        if tem_vetorial and tem_escalar:
            pos_vetorial.append(posicoes[indice] - largura / 2)
            pos_escalar.append(posicoes[indice] + largura / 2)
        elif tem_vetorial:
            pos_vetorial.append(posicoes[indice])
        elif tem_escalar:
            pos_escalar.append(posicoes[indice])

        if tem_vetorial:
            val_vetorial.append(grupo["vetorial"])
        if tem_escalar:
            val_escalar.append(grupo["escalar"])

    plt.figure(figsize=(10, 6))

    if val_vetorial:
        plt.bar(pos_vetorial, val_vetorial, largura, label="Vetorial")
    if val_escalar:
        plt.bar(pos_escalar, val_escalar, largura, label="Escalar")

    plt.xlabel("Tamanho da matriz (n)")
    plt.ylabel("Tempo (ms)")
    plt.title(f"Comparacao de desempenho - Grupo {indice_bloco}")
    plt.xticks(posicoes, [grupo["n"] for grupo in grupos])
    plt.grid(axis="y", linestyle="--", alpha=0.5)
    plt.legend()
    plt.tight_layout()
    plt.savefig(f"grafico_tempos_{indice_bloco}.png", dpi=300)
    plt.close()


def main():
    medidas = ler_medidas(ARQUIVO_CSV)
    grupos = montar_grupos(tamanhos, medidas)

    if not grupos:
        raise ValueError("Nenhuma medicao valida foi encontrada em tempos.csv.")

    quantidade_blocos = math.ceil(len(grupos) / TAMANHO_BLOCO)

    for indice_bloco in range(quantidade_blocos):
        inicio = indice_bloco * TAMANHO_BLOCO
        fim = inicio + TAMANHO_BLOCO
        gerar_grafico(grupos[inicio:fim], indice_bloco + 1)


if __name__ == "__main__":
    main()
