"""Etapa 1 — segmentação em ST (~40 palavras, cortando em pontuação) e lematização.
Entrada: corpus_iramuteq_somar.txt  |  Saída: segmentos.csv"""
import re, csv, sys, simplemma
CORPUS = sys.argv[1] if len(sys.argv)>1 else "corpus_iramuteq_somar.txt"
# palavras gramaticais + marcas de oralidade (equivalente às formas suplementares do IRaMuTeQ)
STOP = set("""a à ao aos as às o os um uma uns umas de da das do dos dum duma em na nas no nos num numa por pela pelas pelo pelos
para pra pro pros pras com sem sob sobre entre até após ante contra desde perante e ou mas nem que se porque pois porém
como quando onde quanto enquanto embora caso então assim também já ainda só sempre nunca mais menos muito muita muitos muitas
pouco pouca bem mal tão tanto tanta lá cá aqui ali aí agora hoje depois antes logo talvez sim não né tá ta tô to ah oh ó olha
eh hum uhum aham ok certo tipo coisa coisas negócio gente eu tu ele ela nós vós eles elas você vocês me te se nos lhe lhes
mim ti si comigo contigo conosco meu minha meus minhas teu tua seu sua seus suas nosso nossa nossos nossas dele dela deles delas
este esta estes estas esse essa esses essas aquele aquela aqueles aquelas isto isso aquilo outro outra outros outras mesmo mesma
todo toda todos todas tudo nada algo alguém ninguém algum alguma alguns algumas nenhum nenhuma cada qual quais quem qualquer
ser estar ter haver ir vir fazer dar ficar poder dizer falar achar ver saber querer conseguir deixar acontecer existir passar
sendo sido estado tendo havido indo vindo feito vou vai vamos vão foi era é são está estão tem têm há tinha ter
aliás inclusive exatamente realmente justamente basicamente principalmente geralmente normalmente praticamente simplesmente
nisso nesse nessa nesses nessas neste nesta disso desse dessa desses dessas deste desta daquele daquela naquele naquela daí dali aonde pelo então tal mano cara beleza claro verdade porque porquê enfim aham obrigado obrigada quer querer dois duas três quatro cinco seis dez cem mil primeiro segundo terceiro exemplo forma jeito vez vezes parte lado questão caso dia ano anos hora momento sentido nível ponto""".split())
KEEP_SHORT = {"osc","sre","see","ded"}
FIX={"professora":"professor","professoras":"professor","professores":"professor","professorar":"professor","preciso":"precisar",
     "alunos":"aluno","meninos":"menino","menina":"menino","meninas":"menino","diretora":"diretor","diretoras":"diretor",
     "coordenadora":"coordenador","estudantes":"estudante","pais":"pai","mães":"mãe","quarta":"quarta_feira","quinta":"quinta_feira","sexta":"sexta_feira",
     "interclasse":"interclasse","interclasses":"interclasse","falo":"falar","feira":"feira"}
def lemma(w):
    if "_" in w: return w
    if w in FIX: return FIX[w]            # expressões compostas e categorias já unidas
    return simplemma.lemmatize(w, lang="pt")
def tokens(seg):
    out=[]
    for w in re.findall(r"[a-záéíóúâêôãõàçü_]+", seg.lower()):
        if w in STOP: continue
        l=lemma(w)
        if l in STOP or (len(l)<3 and l not in KEEP_SHORT): continue
        out.append(l)
    return out
def segmentar(par, alvo=40, maxi=60):
    frases=re.split(r"(?<=[.!?;])\s+", par.strip())
    segs, cur = [], []
    for f in frases:
        w=f.split()
        while len(w)>maxi:                    # frase longa: corta em vírgula perto do alvo
            corte=next((i+1 for i in range(alvo-8, min(len(w),maxi)) if w[i].endswith(",")), alvo)
            if cur: segs.append(" ".join(cur)); cur=[]
            segs.append(" ".join(w[:corte])); w=w[corte:]
        cur+=w
        if len(cur)>=alvo: segs.append(" ".join(cur)); cur=[]
    if cur:
        if segs and len(cur)<alvo/3: segs[-1]+=" "+" ".join(cur)
        else: segs.append(" ".join(cur))
    return segs
rows=[]; meta=None; n=0
for line in open(CORPUS, encoding="utf-8"):
    line=line.strip()
    if line.startswith("****"):
        meta=dict(re.findall(r"\*(\w+?)_(\w+)", line)); continue
    if not line or meta is None: continue
    for s in segmentar(line):
        n+=1; tk=tokens(s)
        rows.append(dict(st=f"ST{n:05d}", ent=meta["ent"], perf=meta["perf"], esc=meta["esc"],
                         vinc=meta["vinc"], sit=meta["sit"], n_palavras=len(s.split()),
                         texto=s, lemas=" ".join(tk)))
with open("segmentos.csv","w",newline="",encoding="utf-8") as f:
    w=csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
print(len(rows),"segmentos;", sum(r['n_palavras'] for r in rows),"palavras")
