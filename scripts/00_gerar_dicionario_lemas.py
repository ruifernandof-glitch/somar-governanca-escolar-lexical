"""Etapa 0 — gera dicionario_lemas.csv (forma -> lema) e palavras_excluidas.txt.
Lematizador: simplemma (pt) + correções manuais FIX definidas em 01_preparar_segmentos.py.
Esta é a ÚNICA etapa em Python da análise; o restante (01-04) roda em R e lê o dicionário pronto.
Uso: python3 00_gerar_dicionario_lemas.py [corpus_iramuteq_somar.txt]"""
import re, csv, sys, os
here=os.path.dirname(os.path.abspath(__file__))
src=open(os.path.join(here,'01_preparar_segmentos.py'),encoding='utf-8').read().split('def tokens')[0]
ns={}; exec(src.replace('CORPUS = sys.argv','CORPUS = ["",""]'), ns)   # importa STOP, FIX e lemma()
CORPUS=sys.argv[1] if len(sys.argv)>1 else "corpus_iramuteq_somar.txt"
forms=set(re.findall(r"[a-záéíóúâêôãõàçü_]+", open(CORPUS,encoding='utf-8').read().lower()))
with open("dicionario_lemas.csv","w",newline="",encoding="utf-8") as f:
    w=csv.writer(f); w.writerow(["forma","lema"])
    for x in sorted(forms): w.writerow([x, ns['lemma'](x)])
open("palavras_excluidas.txt","w",encoding="utf-8").write("\n".join(sorted(ns['STOP']))+"\n")
print(len(forms),"formas")
