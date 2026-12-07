# =============================================================================
# Governança escolar no Projeto Somar — análise lexical exploratória
# Etapas: estatísticas textuais · CHD (método de Reinert) · AFC · especificidades
#         · análise de similitude · nuvem de palavras
# Entrada: segmentos.csv (gerado por 01_preparar_segmentos.R)
# Pacotes: Matrix, FactoMineR, igraph, ggplot2, ggrepel, wordcloud (todos no CRAN)
# A CHD é uma implementação própria, em classificação simples, inspirada no método de
# Reinert (1990): bipartições sucessivas da maior classe pelo 1º fator de uma AFC sobre a
# matriz binária ST × formas, seguidas de realocação dos segmentos para maximizar o
# qui-quadrado entre as duas subclasses. O corte inicial é procurado entre 10% e 90% dos
# ST ordenados no fator (evita partições degeneradas). NÃO foi validada como equivalente
# ao IRaMuTeQ nem ao pacote rainette (que oferece classificação dupla); os resultados
# devem ser conferidos nessas ferramentas.
# =============================================================================
suppressPackageStartupMessages({
  library(Matrix); library(FactoMineR); library(igraph)
  library(ggplot2); library(ggrepel); library(wordcloud)
})
set.seed(as.integer(Sys.getenv("SEED", 2026)))

st <- read.csv(Sys.getenv("SEGMENTOS", "segmentos.csv"), encoding = "UTF-8", stringsAsFactors = FALSE)
st$lemas[is.na(st$lemas)] <- ""
# Por padrão, exclui as respostas à pergunta sobre trajetória profissional (bloco 1 do
# roteiro), marcadas no corpus com -*traj_sim. A marcação é por pergunta, não por conteúdo:
# alguns desses trechos também tratam de papéis e decisões (ver trechos_trajetoria_para_revisao.csv).
# Para incluí-los: SEM_TRAJETORIA=0 (comparação no relatório, seção de estabilidade).
if (Sys.getenv("SEM_TRAJETORIA", "1") == "1") st <- st[st$traj != "sim", ]
if (Sys.getenv("EXCLUIR_ENT") != "") st <- st[as.integer(st$ent) != as.integer(Sys.getenv("EXCLUIR_ENT")), ]   # teste de composição
OUT <- Sys.getenv("SAIDA", "resultados"); dir.create(OUT, showWarnings = FALSE)

# ---------------------------------------------------------------- 1. Estatísticas
todas <- unlist(strsplit(tolower(st$texto), "[^\\p{L}_]+", perl = TRUE))
todas <- todas[todas != ""]
freq_formas <- table(todas)
lemas_lista <- strsplit(st$lemas, " ")
freq_lemas <- sort(table(unlist(lemas_lista)), decreasing = TRUE)
est <- data.frame(
  indicador = c("Textos (entrevistas)", "Segmentos de texto (ST)", "Ocorrências",
                "Formas distintas", "Hápax (formas com frequência 1)", "% de hápax sobre formas",
                "Lemas ativos distintos", "Lemas ativos com frequência >= 3", "Média de ocorrências por texto"),
  valor = c(length(unique(st$ent)), nrow(st), length(todas), length(freq_formas),
            sum(freq_formas == 1), round(100 * mean(freq_formas == 1), 1),
            length(freq_lemas), sum(freq_lemas >= 3), round(length(todas) / length(unique(st$ent)))))
write.csv(est, file.path(OUT, "01_estatisticas_textuais.csv"), row.names = FALSE, fileEncoding = "UTF-8")
png(file.path(OUT, "01_zipf.png"), 1600, 1100, res = 200)
plot(log(seq_along(freq_formas)), log(sort(as.numeric(freq_formas), decreasing = TRUE)),
     pch = 20, cex = .5, xlab = "log(posto)", ylab = "log(frequência)", main = "Diagrama de Zipf")
dev.off()

# ---------------------------------------------------------------- 2. Matriz ST × lemas
MIN_FREQ <- 3
voc <- names(freq_lemas)[freq_lemas >= MIN_FREQ]
ii <- rep(seq_along(lemas_lista), lengths(lemas_lista))
jj <- match(unlist(lemas_lista), voc)
ok <- !is.na(jj)
X <- sparseMatrix(i = ii[ok], j = jj[ok], x = 1, dims = c(nrow(st), length(voc)),
                  dimnames = list(st$st, voc))
X@x[] <- 1                                   # presença/ausência (binária, como no IRaMuTeQ)
classificaveis <- which(rowSums(X) >= 3)     # ST com pelo menos 3 formas ativas

# ---------------------------------------------------------------- 3. CHD de Reinert
chi2_tab <- function(a, b) {                 # a, b: vetores de frequência das formas em cada grupo
  tot <- a + b; ok <- tot > 0; a <- a[ok]; b <- b[ok]; tot <- tot[ok]
  na <- sum(a); nb <- sum(b); n <- na + nb
  ea <- tot * na / n; eb <- tot * nb / n
  sum((a - ea)^2 / ea + (b - eb)^2 / eb)
}
split_reinert <- function(M) {
  M <- M[, colSums(M) > 0, drop = FALSE]
  P <- M / sum(M); r <- rowSums(P); cc <- colSums(P)
  S <- Diagonal(x = 1 / sqrt(r)) %*% (P - r %o% cc) %*% Diagonal(x = 1 / sqrt(cc))
  u <- svd(as.matrix(S), nu = 1, nv = 0)$u[, 1]
  ord <- order(u / sqrt(r))
  cs <- apply(M[ord, , drop = FALSE], 2, cumsum)
  tot <- colSums(M)
  # corte ao longo do 1º fator; busca restrita a 10%–90% dos ST para evitar
  # bipartições degeneradas (um ST isolado gera qui-quadrado artificialmente alto)
  rng <- ceiling(.1 * nrow(M)):floor(.9 * nrow(M))
  chis <- sapply(rng, function(k) chi2_tab(cs[k, ], tot - cs[k, ]))
  k <- rng[which.max(chis)]
  g <- rep(2L, nrow(M)); g[ord[1:k]] <- 1L
  # realocação: troca de grupo se aumentar o qui-quadrado (até convergir)
  ta <- colSums(M[g == 1, , drop = FALSE]); tb <- tot - ta; best <- chi2_tab(ta, tb)
  repeat {
    mudou <- FALSE
    for (d in sample(nrow(M))) {
      v <- M[d, ]
      if (g[d] == 1 && sum(g == 1) > 1) { na <- ta - v; nb <- tb + v } else
      if (g[d] == 2 && sum(g == 2) > 1) { na <- ta + v; nb <- tb - v } else next
      ch <- chi2_tab(na, nb)
      if (ch > best + 1e-9) { best <- ch; ta <- na; tb <- nb; g[d] <- 3L - g[d]; mudou <- TRUE }
    }
    if (!mudou) break
  }
  list(g = g, chi2 = best)
}
K_MAX <- 10; MIN_CLASSE <- 20
grupo <- rep(1L, length(classificaveis)); arvore <- list(); prox <- 2L
Xc <- X[classificaveis, ]
while (length(unique(grupo)) < K_MAX) {
  tam <- table(grupo); alvo <- as.integer(names(tam)[which.max(tam)])
  idx <- which(grupo == alvo)
  if (length(idx) < 2 * MIN_CLASSE) break
  sp <- split_reinert(as.matrix(Xc[idx, ]))
  if (min(table(sp$g)) < MIN_CLASSE) break
  grupo[idx[sp$g == 2]] <- prox
  arvore[[length(arvore) + 1]] <- data.frame(pai = alvo, filho1 = alvo, filho2 = prox, chi2 = sp$chi2,
                                            n1 = sum(sp$g == 1), n2 = sum(sp$g == 2))
  prox <- prox + 1L
}
arvore <- do.call(rbind, arvore)
write.csv(arvore, file.path(OUT, "03_hierarquia_particoes.csv"), row.names = FALSE)

# corte da árvore em k classes (desfaz as últimas bipartições)
cortar <- function(k) {
  g <- grupo
  if (k < nrow(arvore) + 1) for (s in nrow(arvore):k) g[g == arvore$filho2[s]] <- arvore$pai[s]
  g
}
cortar_rotulos <- function(k) as.integer(factor(cortar(k)))
perfil_classes <- function(cl, M) {
  out <- list()
  for (c in sort(unique(cl))) {
    inn <- cl == c
    a <- colSums(M[inn, , drop = FALSE]); b <- colSums(M[!inn, , drop = FALSE])
    n1 <- sum(inn); n2 <- sum(!inn); N <- n1 + n2; tot <- a + b
    e <- tot * n1 / N
    # qui-quadrado 2×2 (presença da forma × pertença à classe), com sinal
    O <- cbind(a, n1 - a, b, n2 - b); E <- cbind(e, n1 - e, tot - e, n2 - (tot - e))
    chi <- rowSums((O - E)^2 / pmax(E, 1e-9)) * sign(a - e)
    out[[c]] <- data.frame(classe = c, forma = names(a), f_classe = a, f_total = tot,
                           pct = round(100 * a / pmax(tot, 1), 1), chi2 = round(chi, 2),
                           p = signif(pchisq(abs(chi), 1, lower.tail = FALSE), 3))
  }
  do.call(rbind, out)
}
# escolha de k: classes com >= 5% dos ST e todas com vocabulário significativo
diag_k <- do.call(rbind, lapply(2:min(8, nrow(arvore) + 1), function(k) {
  cl <- cortar_rotulos(k); tb <- table(cl)
  data.frame(k = k, menor_classe_pct = round(100 * min(tb) / length(cl), 1),
             tamanhos = paste(tb, collapse = "/"))
}))
write.csv(diag_k, file.path(OUT, "03_escolha_k.csv"), row.names = FALSE)
ks <- 2:min(8, nrow(arvore) + 1)
part <- data.frame(st = st$st[classificaveis], sapply(ks, cortar_rotulos)); names(part)[-1] <- paste0("k", ks)
write.csv(part, file.path(OUT, "03_classes_por_st.csv"), row.names = FALSE)
if (Sys.getenv("SO_PARTICOES") == "1") quit(save = "no")
# k = 2 é a solução de referência por parcimônia: alta concordância entre sementes, classes de tamanho
# equilibrado e leitura temática clara. NÃO é a única partição estável: com os trechos de trajetória,
# k = 3 também se reproduz entre sementes (ver 03_estabilidade.R e o relatório). A retirada da E15
# altera bastante a partição. Para explorar subdivisões: K_CLASSES=3 ou 4.
K <- as.integer(Sys.getenv("K_CLASSES", 2))
ids_k <- sort(unique(cortar(K))); cl <- cortar_rotulos(K)
st$classe <- NA; st$classe[classificaveis] <- cl
aproveitamento <- round(100 * length(classificaveis) / nrow(st), 1)

prof <- perfil_classes(cl, as.matrix(Xc))
prof_sig <- prof[prof$chi2 >= 3.84, ]
prof_sig <- prof_sig[order(prof_sig$classe, -prof_sig$chi2), ]
write.csv(prof_sig, file.path(OUT, "03_formas_por_classe.csv"), row.names = FALSE, fileEncoding = "UTF-8")

# segmentos típicos (soma do qui-quadrado das formas da classe presentes no ST)
tip <- do.call(rbind, lapply(1:K, function(c) {
  p <- prof_sig[prof_sig$classe == c, ]; w <- setNames(p$chi2, p$forma)
  ids <- classificaveis[cl == c]
  sc <- sapply(lemas_lista[ids], function(l) sum(w[intersect(unique(l), names(w))], na.rm = TRUE))
  o <- order(-sc)[1:min(12, length(ids))]
  data.frame(classe = c, score = round(sc[o], 1), ent = st$ent[ids[o]], perf = st$perf[ids[o]],
             esc = st$esc[ids[o]], texto = st$texto[ids[o]])
}))
write.csv(tip, file.path(OUT, "03_segmentos_tipicos.csv"), row.names = FALSE, fileEncoding = "UTF-8")

# variáveis associadas a cada classe
vars <- c("perf", "esc", "vinc", "sit", "traj", "ent")
assoc <- do.call(rbind, lapply(vars, function(v) do.call(rbind, lapply(1:K, function(c) {
  x <- st[classificaveis, v]; inn <- cl == c
  do.call(rbind, lapply(unique(x), function(m) {
    a <- sum(inn & x == m); n1 <- sum(inn); tot <- sum(x == m); N <- length(x); e <- tot * n1 / N
    O <- c(a, n1 - a, tot - a, N - n1 - tot + a); E <- c(e, n1 - e, tot - e, N - n1 - tot + e)
    chi <- sum((O - E)^2 / E) * sign(a - e)
    data.frame(classe = c, variavel = v, modalidade = m, n_classe = a, n_total = tot,
               pct = round(100 * a / tot, 1), chi2 = round(chi, 2))
  }))
}))))
assoc <- assoc[!is.na(assoc$chi2), ]
write.csv(assoc[assoc$chi2 >= 3.84, ], file.path(OUT, "03_variaveis_por_classe.csv"), row.names = FALSE)
resumo <- data.frame(classe = 1:K, n_st = as.vector(table(cl)),
                     pct = round(100 * as.vector(table(cl)) / length(cl), 1),
                     formas_principais = sapply(1:K, function(c)
                       paste(head(prof_sig$forma[prof_sig$classe == c], 15), collapse = ", ")),
                     variaveis = sapply(1:K, function(c) { a <- assoc[assoc$classe == c & assoc$chi2 >= 3.84 & assoc$variavel != "ent", ]
                       if (!nrow(a)) "" else paste(paste0(a$variavel, "_", a$modalidade, " (", a$chi2, ")"), collapse = "; ") }),
                     entrevistas = sapply(1:K, function(c) { a <- assoc[assoc$classe == c & assoc$chi2 >= 3.84 & assoc$variavel == "ent", ]
                       a <- a[order(-a$chi2), ]; paste(paste0("E", a$modalidade), collapse = ", ") }))
write.csv(resumo, file.path(OUT, "03_resumo_classes.csv"), row.names = FALSE, fileEncoding = "UTF-8")
cat(sprintf("CHD: %d classes; %.1f%% dos ST entraram na classificação (>= 3 formas ativas)\n", K, aproveitamento))

# dendrograma com tamanhos e formas
pal <- c("#C0392B", "#2E86C1", "#28B463", "#AF7AC5", "#E67E22", "#16A085", "#7F8C8D", "#D4AC0D")
merge_k <- arvore[seq_len(K - 1), ]
leaf_order <- c(1)
for (s in seq_len(nrow(merge_k))) { p <- merge_k$pai[s]; pos <- match(p, leaf_order)
  leaf_order <- append(leaf_order, merge_k$filho2[s], after = pos) }
lev <- ids_k
png(file.path(OUT, "03_dendrograma_chd.png"), 2400, 1700, res = 200)
par(mar = c(1, 1, 3, 1))
topo <- K + 6
plot(NA, xlim = c(0.4, K + 0.6), ylim = c(0, topo), axes = FALSE, xlab = "", ylab = "",
     main = sprintf("CHD (Reinert) — %d classes · %d ST com >= 3 formas ativas (%.1f%%)", K, length(cl), aproveitamento))
base <- K + 1.6                                     # topo das caixas das classes
node <- setNames(lapply(seq_along(leaf_order), function(i) c(x = i, y = base)), leaf_order)
for (s in rev(seq_len(nrow(merge_k)))) {            # sobe a árvore desfazendo as partições
  a <- node[[as.character(merge_k$pai[s])]]; b <- node[[as.character(merge_k$filho2[s])]]
  y <- base + (K - s) * (topo - base - .3) / (K - 1)
  segments(a["x"], a["y"], a["x"], y, lwd = 2); segments(b["x"], b["y"], b["x"], y, lwd = 2)
  segments(a["x"], y, b["x"], y, lwd = 2)
  node[[as.character(merge_k$pai[s])]] <- c(x = mean(c(a["x"], b["x"])), y = y)
}
for (n in leaf_order) {
  c <- match(n, lev); x <- match(n, leaf_order)
  words <- head(prof_sig$forma[prof_sig$classe == c], 12)
  rect(x - .45, 0, x + .45, base, col = adjustcolor(pal[c], .12), border = pal[c])
  text(x, base - .05, sprintf("Classe %d — %s%%", c, resumo$pct[c]), font = 2, col = pal[c], cex = .85, pos = 1)
  text(rep(x, length(words)), seq(base - .75, by = -(base - 1) / 12, length.out = length(words)), words, cex = .72)
}
dev.off()

# ---------------------------------------------------------------- 4. AFC (classes × formas)
top_formas <- unique(unlist(lapply(1:K, function(c) head(prof_sig$forma[prof_sig$classe == c], 25))))
# Com k = 2 a tabela classes × formas tem um único fator; nesse caso as linhas ativas
# passam a ser as entrevistas (as formas continuam coloridas pela classe a que se associam).
if (K >= 3) {
  tab_cf <- t(sapply(1:K, function(c) colSums(as.matrix(Xc[cl == c, top_formas]))))
  rownames(tab_cf) <- paste0("classe_", 1:K)
} else {
  ents_ <- sort(unique(st$ent[classificaveis]))
  tab_cf <- t(sapply(ents_, function(e) colSums(as.matrix(Xc[st$ent[classificaveis] == e, top_formas, drop = FALSE]))))
  rownames(tab_cf) <- sprintf("E%02d", as.integer(ents_))
}
NA_ <- nrow(tab_cf)
sup <- do.call(rbind, lapply(c("perf", "esc"), function(v) {
  m <- unique(st[classificaveis, v])
  t(sapply(m, function(x) colSums(as.matrix(Xc[st[classificaveis, v] == x, top_formas]))))
}))
rownames(sup) <- paste0(rep(c("perf_", "esc_"), c(length(unique(st$perf)), length(unique(st$esc)))),
                        c(unique(st[classificaveis, "perf"]), unique(st[classificaveis, "esc"])))
ca <- CA(as.data.frame(rbind(tab_cf, sup)), row.sup = (NA_ + 1):(NA_ + nrow(sup)), graph = FALSE)
cc <- as.data.frame(ca$col$coord[, 1:2]); cc$forma <- rownames(cc)
cc$classe <- sapply(cc$forma, function(f) { p <- prof_sig[prof_sig$forma == f, ]; p$classe[which.max(p$chi2)] })
rs <- as.data.frame(ca$row.sup$coord[, 1:2]); rs$lab <- rownames(rs)
ra <- as.data.frame(ca$row$coord[, 1:2]); ra$lab <- rownames(ra)
inert <- round(ca$eig[1:2, 2], 1)
g <- ggplot(cc, aes(`Dim 1`, `Dim 2`)) + geom_hline(yintercept = 0, colour = "grey80") +
  geom_vline(xintercept = 0, colour = "grey80") +
  geom_text_repel(aes(label = forma, colour = factor(classe)), size = 3, max.overlaps = 40, seed = 1) +
  { if (K < 3) geom_label(data = ra, aes(label = lab), size = 2.8, colour = "grey20", fill = "grey92", label.size = 0) } +
  geom_point(data = rs, colour = "black", shape = 17, size = 2.5) +
  geom_label_repel(data = rs, aes(label = lab), size = 3, fill = "white", seed = 2) +
  scale_colour_manual(values = pal, name = "Classe") +
  labs(x = paste0("Fator 1 (", inert[1], "%)"), y = paste0("Fator 2 (", inert[2], "%)"),
       title = if (K >= 3) "AFC — formas por classe e variáveis suplementares (perfil, escola)"
               else "AFC — entrevistas × formas (cor = classe da forma); perfil e escola como suplementares") +
  theme_minimal(base_size = 11)
ggsave(file.path(OUT, "04_afc_classes.png"), g, width = 11, height = 8, dpi = 200, bg = "white")

# ---------------------------------------------------------------- 5. Especificidades por perfil e escola
espec <- do.call(rbind, lapply(c("perf", "esc"), function(v) {
  x <- st[classificaveis, v]
  do.call(rbind, lapply(unique(x), function(m) {
    p <- perfil_classes(ifelse(x == m, 1, 2), as.matrix(Xc)); p <- p[p$classe == 1 & p$chi2 >= 3.84, ]
    p <- head(p[order(-p$chi2), ], 25); if (!nrow(p)) return(NULL)
    data.frame(variavel = v, modalidade = m, forma = p$forma, f = p$f_classe, chi2 = p$chi2)
  }))
}))
write.csv(espec, file.path(OUT, "05_especificidades.csv"), row.names = FALSE, fileEncoding = "UTF-8")

# ---------------------------------------------------------------- 6. Análise de similitude
N_SIM <- 60
top <- names(freq_lemas)[1:N_SIM]
B <- as.matrix(X[, intersect(top, colnames(X))])
co <- crossprod(B); fr <- diag(co)
co <- co / (outer(fr, fr, "+") - co); diag(co) <- 0          # índice de Jaccard
gr <- graph_from_adjacency_matrix(co, mode = "undirected", weighted = TRUE)
arv <- mst(gr, weights = max(E(gr)$weight) + 1 - E(gr)$weight)   # árvore máxima
com <- cluster_fast_greedy(arv, weights = E(arv)$weight)
V(arv)$size <- 4 + 14 * sqrt(colSums(B) / max(colSums(B)))
png(file.path(OUT, "06_similitude.png"), 2600, 2200, res = 220)
plot(arv, vertex.label.cex = .8, vertex.label.color = "black", vertex.frame.color = NA,
     vertex.color = adjustcolor(pal[membership(com) %% length(pal) + 1], .55),
     edge.width = 1 + 6 * E(arv)$weight / max(E(arv)$weight), edge.color = "grey60",
     layout = layout_with_fr(arv, weights = E(arv)$weight), main = "Análise de similitude (árvore máxima, índice de Jaccard entre ST)")
dev.off()
write.csv(data.frame(as_edgelist(arv), jaccard = round(E(arv)$weight, 3)), file.path(OUT, "06_similitude_arestas.csv"), row.names = FALSE)

# ---------------------------------------------------------------- 7. Nuvem de palavras
png(file.path(OUT, "07_nuvem.png"), 2000, 2000, res = 250)
wordcloud(names(freq_lemas)[1:120], as.numeric(freq_lemas)[1:120], scale = c(4, .5),
          random.order = FALSE, colors = c("#7F8C8D", "#2E86C1", "#C0392B"))
dev.off()
cat("OK — resultados em ./resultados\n")
