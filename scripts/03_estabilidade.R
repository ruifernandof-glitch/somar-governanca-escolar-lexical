# =============================================================================
# Etapa 3 — sensibilidade e estabilidade da CHD (solução de referência: k = 2)
# A. Sementes: a ordem de realocação dos ST é aleatória. ARI entre 5 sementes, k = 3 a 8,
#    com e sem os trechos de trajetória (k = 2 a 8).
# B. Composição de cada classe entre sementes: índice de Jaccard entre os conjuntos de ST
#    de cada classe de referência e da classe correspondente.
# C. Composição do corpus: retira uma entrevista por vez (15 rodadas); ARI e Jaccard por classe
#    sobre os ST em comum.
# D. Segmentação (ST de 30 e 50 palavras) e lematização (sem lematizar): os ST mudam, então a
#    comparação é pelo vocabulário — Jaccard entre as 30 formas mais associadas a cada classe.
# Observação: o ARI vale 1 para partições idênticas, ~0 para concordância ao acaso e pode ser negativo.
# Uso: Rscript 03_estabilidade.R  (após 01 e 02; chama os dois scripts várias vezes)
# =============================================================================
K <- as.integer(Sys.getenv("K_REF", 2))
kcol <- paste0("k", K)
ari <- function(a, b) {
  t <- table(a, b); c2 <- function(x) sum(choose(x, 2))
  ea <- c2(rowSums(t)) * c2(colSums(t)) / choose(sum(t), 2); mx <- (c2(rowSums(t)) + c2(colSums(t))) / 2
  (c2(t) - ea) / (mx - ea)
}
perms <- function(v) if (length(v) <= 1) list(v) else do.call(c, lapply(seq_along(v), function(i) lapply(perms(v[-i]), function(p) c(v[i], p))))
casar <- function(ref, alt) {          # associa classes de 'alt' às de 'ref' maximizando a sobreposição
  t <- table(factor(ref, 1:K), factor(alt, 1:K)); best <- NULL; bs <- -1
  for (p in perms(1:K)) { s <- sum(t[cbind(1:K, p)]); if (s > bs) { bs <- s; best <- p } }
  sapply(1:K, function(c) { A <- ref == c; B <- alt == best[c]; sum(A & B) / sum(A | B) })
}
roda02 <- function(out, env = character(0)) {
  if (!file.exists(file.path(out, "03_classes_por_st.csv")))
    system2("Rscript", "02_analise_reinert.R", env = c(env, sprintf("SAIDA=%s", out)), stdout = FALSE, stderr = FALSE)
  out
}
dir.create("estabilidade", showWarnings = FALSE)
ref <- read.csv("resultados/03_classes_por_st.csv")[, c("st", kcol)]
ref_formas <- read.csv("resultados/03_formas_por_classe.csv", encoding = "UTF-8")
top <- function(f, c, n = 30) head(f$forma[f$classe == c], n)

# ---- A e B: sementes
tabA <- list(); tabB <- list()
for (tr in c("0", "1")) {
  parts <- lapply(c(11, 22, 33, 44, 55), function(s) {
    o <- roda02(file.path("estabilidade", sprintf("traj%s_semente%d", tr, s)),
                c(sprintf("SEED=%d", s), sprintf("SEM_TRAJETORIA=%s", tr), "SO_PARTICOES=1"))
    read.csv(file.path(o, "03_classes_por_st.csv"))
  })
  ks <- Reduce(intersect, lapply(parts, function(p) grep("^k", names(p), value = TRUE)))
  for (k in ks) {
    v <- combn(length(parts), 2, function(pr) { m <- merge(parts[[pr[1]]][, c("st", k)], parts[[pr[2]]][, c("st", k)], by = "st"); ari(m[[2]], m[[3]]) })
    menor <- sapply(parts, function(p) round(100 * min(table(p[[k]])) / nrow(p), 1))
    tabA[[length(tabA) + 1]] <- data.frame(trechos_trajetoria = ifelse(tr == "1", "excluídos", "incluídos"), k = as.integer(sub("k", "", k)),
      ARI_medio = round(mean(v), 2), ARI_min = round(min(v), 2), menor_classe_pct_min = min(menor), menor_classe_pct_max = max(menor))
  }
  if (tr == "1") for (i in seq_along(parts)) {
    m <- merge(ref, parts[[i]][, c("st", kcol)], by = "st")
    tabB[[length(tabB) + 1]] <- data.frame(teste = "semente", variante = c(11, 22, 33, 44, 55)[i], classe_ref = 1:K,
                                           jaccard = round(casar(m[[2]], m[[3]]), 2), ARI = round(ari(m[[2]], m[[3]]), 2))
  }
}
# ---- C: retirar uma entrevista por vez
ents <- sort(unique(as.integer(read.csv("segmentos.csv")$ent)))
for (e in ents) {
  o <- roda02(file.path("estabilidade", sprintf("sem_E%02d", e)), c(sprintf("EXCLUIR_ENT=%d", e), "SO_PARTICOES=1", sprintf("K_CLASSES=%d", K)))
  m <- merge(ref, read.csv(file.path(o, "03_classes_por_st.csv"))[, c("st", kcol)], by = "st")
  tabB[[length(tabB) + 1]] <- data.frame(teste = "sem uma entrevista", variante = sprintf("sem E%02d", e), classe_ref = 1:K,
                                         jaccard = round(casar(m[[2]], m[[3]]), 2), ARI = round(ari(m[[2]], m[[3]]), 2))
}
# ---- D: segmentação e lematização (comparação pelo vocabulário)
dic <- read.csv("dicionario_lemas.csv", encoding = "UTF-8"); lem <- setNames(dic$lema, dic$forma)
for (v in list(c("ALVO=30", "st30"), c("ALVO=50", "st50"), c("SEM_LEMATIZACAO=1", "sem_lema"))) {
  seg <- file.path("estabilidade", paste0("segmentos_", v[2], ".csv"))
  if (!file.exists(seg)) system2("Rscript", "01_preparar_segmentos.R", env = c(v[1], sprintf("SEGMENTOS=%s", seg)), stdout = FALSE)
  o <- roda02(file.path("estabilidade", v[2]), c(sprintf("SEGMENTOS=%s", seg), sprintf("K_CLASSES=%d", K)))
  f <- read.csv(file.path(o, "03_formas_por_classe.csv"), encoding = "UTF-8")
  if (v[2] == "sem_lema") f$forma <- ifelse(is.na(lem[f$forma]), f$forma, lem[f$forma])
  J <- sapply(1:K, function(c) sapply(1:K, function(d) { a <- top(ref_formas, c); b <- unique(top(f, d, 30))
                                                          length(intersect(a, b)) / length(union(a, b)) }))
  p <- perms(1:K); best <- p[[which.max(sapply(p, function(q) sum(J[cbind(q, 1:K)])))]]
  tabB[[length(tabB) + 1]] <- data.frame(teste = "segmentação/lematização", variante = v[2], classe_ref = 1:K,
                                         jaccard = round(J[cbind(best, 1:K)], 2), ARI = NA)
}
A <- do.call(rbind, tabA); B <- do.call(rbind, tabB)
write.csv(A, "estabilidade/estabilidade_ari_por_k.csv", row.names = FALSE, fileEncoding = "UTF-8")
write.csv(B, "estabilidade/estabilidade_por_classe.csv", row.names = FALSE, fileEncoding = "UTF-8")
S <- aggregate(jaccard ~ teste + classe_ref, B, function(x) c(media = round(mean(x), 2), minimo = min(x)))
print(A, row.names = FALSE); print(S, row.names = FALSE)
