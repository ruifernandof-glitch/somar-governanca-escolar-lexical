# Dados (acesso mediante solicitação)

Esta pasta fica vazia no repositório. Os arquivos não são publicados: ficam com os autores e estão
descritos no registro do Zenodo DOI
[10.5281/zenodo.24950573](https://doi.org/10.5281/zenodo.24950573), que explica como solicitar acesso.

Depois de obter o acesso, copie para esta pasta:

| Arquivo | Conteúdo |
| --- | --- |
| `corpus_iramuteq_somar.txt` | Corpus não identificado, formato IRaMuTeQ (15 entrevistas, 80.631 palavras) |
| `dicionario_lemas.csv` | Dicionário forma → lema (6.041 formas) |
| `palavras_excluidas.txt` | Palavras gramaticais e marcas de oralidade excluídas |

Confira a integridade antes de rodar a análise, a partir da raiz do repositório:

    sha256sum -c dados/CHECKSUMS_dados.sha256
