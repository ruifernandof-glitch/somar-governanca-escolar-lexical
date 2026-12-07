# Método: preparação do corpus e análise lexical

## 1. Participantes e corpus

Foram realizadas 15 entrevistas semiestruturadas, registradas em 17 arquivos de transcrição (duas
entrevistas tiveram duas sessões). Os participantes foram:

- representantes da SEE/MG (E01);
- representantes da OSC parceira (E02–E04);
- dirigentes e coordenação da Escola A (E05, E06) e a direção da Escola B (E07);
- oito professores, atuais e ex-professores (E08–E15).

O roteiro foi adaptado a cada perfil. Por isso, parte da diferença de vocabulário entre grupos
decorre das perguntas.

Corpus final: 80.631 palavras e 1.898 segmentos de texto (ST), incluindo os de trajetória.

## 2. Preparação do corpus

A preparação seguiu 9 etapas, aplicadas à versão confidencial das transcrições.

| Etapa | Procedimento | Critério |
| --- | --- | --- |
| 1. Conversão | .docx → texto (pandoc, `-t plain --wrap=none`) | Sem edição manual |
| 2. Separação de falas | Divisão em turnos | Rótulos de falante de cada transcrição |
| 3. Pontuação | Semelhança de cada turno com uma pergunta | Sequências de 4 palavras do roteiro e frases repetidas em ≥ 4 entrevistas |
| 4. Regiões invertidas | Correção de trechos com entrevistadora e participante trocados | Algoritmo de Viterbi, penalidade 2,5 por troca |
| 5. Correções manuais | 11 turnos reatribuídos | Leitura do conteúdo |
| 6. Anonimização | 292 substituições de pessoas, escolas e lugares | Lista ordenada de padrões; códigos de entrevista e de papel |
| 7. Falas da entrevistadora | 86 trechos removidos das respostas | Leitura frase a frase; perguntas retóricas dos participantes mantidas |
| 8. Repetições | 254 frases removidas, em blocos (E03: 175; E05: 79) | Bloco de ≥ 3 frases seguidas já ditas (≥ 80% dos 6-gramas repetidos) |
| 9. Montagem | Arquivo no formato IRaMuTeQ | Linha `****` com variáveis; expressões compostas com `_`; marcas `-*traj_sim/nao` |

Rodar a cadeia do zero, a partir das transcrições originais, reproduz o corpus byte a byte
(SHA-256 `bacdfe5e…f1fb2`).

**Trechos de trajetória.** Foram marcadas como trajetória 48 respostas à pergunta sobre trajetória
e formação, somando 217 ST. A marcação seguiu a pergunta feita, e não o conteúdo da resposta.
Esses trechos ficam fora da análise principal e entram nos testes de sensibilidade.

## 3. Análise lexical

1. **Segmentação.** ST de cerca de 40 palavras (máximo de 60), com corte na pontuação final.
   Na análise principal entram 1.681 ST.
2. **Lematização.** Feita com o simplemma 2.0.0 (português), mais correções manuais.
   Palavras gramaticais e marcas de oralidade foram excluídas.
3. **Matriz.** Matriz binária ST × lemas, com lemas de frequência ≥ 3.
   Cada ST classificado precisa de ≥ 3 formas ativas.
4. **CHD (Reinert).** Divide-se sempre a maior classe.
   - O corte usa o 1º fator de uma análise de correspondência e maximiza o χ².
   - O corte é procurado entre 10% e 90% dos ST.
   - Depois, os ST são realocados entre as classes até convergir.
   - O processo para em 10 classes ou quando uma classe teria menos de 20 ST.
   - Semente: 2026.
5. **Número de classes.** A escolha considerou a concordância entre sementes, o tamanho da menor
   classe, a sensibilidade à composição do corpus e a pertinência temática. Resultado: k = 2.
6. **Perfil das classes.** χ² 2×2 (≥ 3,84; gl = 1) para formas e variáveis.
7. **AFC.** Feita com o FactoMineR, sobre uma tabela entrevistas × as 25 formas mais associadas a
   cada classe. Perfil e escola entram como variáveis suplementares. A posição de uma entrevista
   indica perfil lexical, não concordância de opinião.
8. **Similitude.** Índice de Jaccard entre os 60 lemas mais frequentes e árvore máxima (`igraph`).
9. **Estabilidade.** Os testes foram:
   - cinco sementes (ARI);
   - Jaccard por classe;
   - retirada de uma entrevista por vez;
   - ST de 30 e de 50 palavras;
   - análise sem lematização;
   - inclusão dos trechos de trajetória.

   Nos testes de segmentação e de lematização, comparou-se o vocabulário: Jaccard entre as
   30 formas mais associadas a cada classe.
10. **Matriz GovEduc.** Índice de localização por palavras-chave nas quatro dimensões do modelo.
    Serve para localizar trechos. Não mede as dimensões.

## 4. Limites

- A implementação da CHD é própria e não foi validada como equivalente ao IRaMuTeQ ou ao `rainette`.
- Perfil e escola estão confundidos no material: na Escola A foram ouvidos gestores; na Escola B,
  sobretudo professores.
- As exclusões das etapas 7 e 8 foram feitas por leitura e por regras textuais, sem conferência
  sistemática com os áudios.
