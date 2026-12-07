# Governança escolar no Projeto Somar — análise lexical das entrevistas

Código, parâmetros e resultados agregados da análise lexical da dissertação de mestrado
**"Governança escolar no Projeto Somar: uma análise a partir do modelo GovEduc"**
(Silvia Elaine Massoli; orientação: Prof. Dr. Rui Fernando Correia Ferreira),
Programa de Pós-Graduação em Administração, Centro Universitário Unihorizontes, 2026.

> *English summary:* R code, parameters and aggregate outputs of a descending hierarchical
> classification (Reinert method), correspondence analysis, specificities, similarity analysis
> and stability tests applied to 15 de-identified interviews on school governance in a
> state–NGO shared-management pilot in Minas Gerais, Brazil. The interview corpus is available
> only under restricted access (see *Acesso aos dados*).

## O que está aqui

| Pasta / arquivo | Conteúdo |
| --- | --- |
| `scripts/` | `00_gerar_dicionario_lemas.py` (opcional, Python) e `01`–`04` em R |
| `executar_analise.sh` | Reexecuta toda a análise a partir do corpus |
| `PARAMETROS.txt` | Parâmetros exatos de cada resultado (sementes, tamanhos de segmento, limiares) |
| `resultados/` | Saídas agregadas: estatísticas, classes, formas, variáveis, especificidades, similitude, figuras, estabilidade e cobertura da matriz GovEduc |
| `docs/metodo.md` | Passo a passo da preparação do corpus e da análise, com os critérios adotados |
| `dados/LEIA-ME.md` | Como obter o corpus e conferir sua integridade |
| `ambiente/` | Versões de R, pacotes e ferramentas usadas |
| `CHECKSUMS.sha256` | SHA-256 de todos os arquivos deste repositório |

Os arquivos que contêm trechos das entrevistas não estão neste repositório. São eles: o corpus, os
registros de revisão, os segmentos típicos de cada classe e a matriz de evidências.

## Acesso aos dados

O corpus não identificado (`corpus_iramuteq_somar.txt`, 15 entrevistas, 80.631 palavras) e os
arquivos com trechos **não são publicados**. Eles ficam com os autores e estão descritos, com as
somas SHA-256, em um registro do Zenodo: DOI
[10.5281/zenodo.24950573](https://doi.org/10.5281/zenodo.24950573).
O acesso é concedido mediante solicitação justificada aos autores, para fins de verificação
científica, nos limites autorizados pelo Comitê de Ética em Pesquisa.

Motivo da restrição: os nomes foram substituídos por códigos, mas o piloto envolve três escolas
identificadas publicamente. Por isso, a combinação de cargo, escola e episódio pode permitir o
reconhecimento indireto dos participantes. A tabela de correspondência e os scripts de
anonimização não são compartilhados.

## Como reproduzir

1. Instale R (≥ 4.1) com `Matrix`, `FactoMineR`, `igraph`, `ggplot2`, `ggrepel` e `wordcloud`.
   Python 3 com `simplemma` 2.0.0 só é necessário para regerar o dicionário de lemas.
2. Obtenha o conjunto de dados no Zenodo e copie o conteúdo da pasta `dados/` para `dados/`.
3. Confira a integridade: `sha256sum -c dados/CHECKSUMS_dados.sha256`.
4. Execute `bash executar_analise.sh`. Leva cerca de 30 minutos, a maior parte em `03_estabilidade.R`.
5. Compare `execucao/CHECKSUMS_resultados.sha256` com os arquivos de `resultados/`.
   No mesmo ambiente (ver `ambiente/`), os CSV são idênticos.

A classificação usa uma implementação própria, em R, do método de Reinert (1990), nos moldes do
IRaMuTeQ (Camargo & Justo, 2013). Essa implementação **não foi validada como equivalente** ao
IRaMuTeQ nem ao pacote `rainette`.

## Resultado principal

- 1.681 segmentos de texto (ST) na análise principal, sem os trechos de trajetória profissional.
  Foram classificados 1.520 (90,4%).
- **Classe 1 — gestão do arranjo:** 755 ST (49,7%). Associada a SEE/MG, OSC, direções e coordenação.
- **Classe 2 — cotidiano docente:** 765 ST (50,3%). Associada a professores e à Escola B.
- **Estabilidade:**
  - Entre sementes: ARI médio de 0,93 com k = 2.
  - Com os trechos de trajetória, k = 3 também é estável (ARI 0,91).
  - Sem a entrevista E15, o ARI cai para 0,44.
  - As duas classes são uma escolha parcimoniosa, e não a única partição estável. Detalhes no Apêndice D da dissertação.

## Ética

A pesquisa foi aprovada pelo Comitê de Ética em Pesquisa do Centro Universitário Unihorizontes e
segue a Resolução CNS nº 510/2016 e a LGPD (Lei nº 13.709/2018).

## Como citar

Use os metadados de `CITATION.cff` ou o DOI da versão arquivada no Zenodo.

## Licença

Código sob licença MIT (`LICENSE`). Documentação e resultados agregados sob CC BY 4.0.
O acesso ao conjunto de dados segue as condições descritas no registro do Zenodo.
