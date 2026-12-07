#!/usr/bin/env bash
# Reproduz toda a análise lexical a partir do corpus não identificado (pasta dados/, obtida no Zenodo).
# Uso: bash executar_analise.sh [pasta_de_trabalho]   (padrão: ./execucao)
# Requisitos: R >= 4.1 com Matrix, FactoMineR, igraph, ggplot2, ggrepel, wordcloud;
#             Python 3 + simplemma 2.0.0 apenas para regerar o dicionário de lemas (REGERAR_DICIONARIO=1).
set -euo pipefail
export LC_ALL=C.UTF-8
AQUI="$(cd "$(dirname "$0")" && pwd)"; W="${1:-$AQUI/execucao}"
if [ ! -f "$AQUI/dados/corpus_iramuteq_somar.txt" ]; then
  echo "Corpus não encontrado em dados/. Veja dados/LEIA-ME.md (acesso restrito no Zenodo)." >&2; exit 1
fi
(cd "$AQUI" && sha256sum -c dados/CHECKSUMS_dados.sha256)
mkdir -p "$W"; cp "$AQUI"/scripts/* "$W"/
cp "$AQUI"/dados/corpus_iramuteq_somar.txt "$AQUI"/dados/dicionario_lemas.csv "$AQUI"/dados/palavras_excluidas.txt "$W"/
cd "$W"
if [ "${REGERAR_DICIONARIO:-0}" = "1" ]; then python3 00_gerar_dicionario_lemas.py corpus_iramuteq_somar.txt; fi
Rscript 01_preparar_segmentos.R                                   # segmentos.csv (ALVO=40)
Rscript 02_analise_reinert.R                                      # resultados/ (K_CLASSES=2, SEM_TRAJETORIA=1, SEED=2026)
SEM_TRAJETORIA=0 SAIDA=sensibilidade_com_trajetoria Rscript 02_analise_reinert.R
K_CLASSES=3 SAIDA=sensibilidade_k3 Rscript 02_analise_reinert.R
K_CLASSES=4 SAIDA=sensibilidade_k4 Rscript 02_analise_reinert.R
SEM_TRAJETORIA=0 K_CLASSES=3 SAIDA=sensibilidade_k3_com_trajetoria Rscript 02_analise_reinert.R
Rscript 03_estabilidade.R                                         # estabilidade/ (~30 min)
Rscript 04_matriz_goveduc.R                                       # matriz_goveduc/
Rscript -e 'sink("sessionInfo.txt"); print(sessionInfo()); sink()'
find resultados sensibilidade_* estabilidade/*.csv matriz_goveduc -name "*.csv" -type f | sort | xargs sha256sum > CHECKSUMS_resultados.sha256
echo "Concluído em $W"
