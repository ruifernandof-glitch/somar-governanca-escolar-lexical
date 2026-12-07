# =============================================================================
# Etapa 1 — segmentação em ST (~40 palavras, cortando na pontuação) e lematização
# Entrada: corpus_iramuteq_somar.txt, dicionario_lemas.csv, palavras_excluidas.txt
# Saída:   segmentos.csv (usado por 02_analise_reinert.R)
# Só usa R base. O dicionário forma→lema foi gerado com o lematizador simplemma
# (português) e corrigido manualmente (ex.: professora→professor, quarta→quarta_feira).
# =============================================================================
corpus <- readLines("corpus_iramuteq_somar.txt", encoding = "UTF-8")
dic    <- read.csv("dicionario_lemas.csv", encoding = "UTF-8", stringsAsFactors = FALSE)
lema   <- setNames(dic$lema, dic$forma)
STOP   <- readLines("palavras_excluidas.txt", encoding = "UTF-8")
MANTER_CURTAS <- c("osc", "sre", "see", "ded")

tokens <- function(s) {
  w <- regmatches(tolower(s), gregexpr("[\\p{L}_]+", tolower(s), perl = TRUE))[[1]]
  w <- w[!w %in% STOP]
  l <- if (Sys.getenv("SEM_LEMATIZACAO") == "1") w else ifelse(grepl("_", w) | is.na(lema[w]), w, lema[w])
  l <- l[!l %in% STOP & (nchar(l) >= 3 | l %in% MANTER_CURTAS)]
  paste(l, collapse = " ")
}
ALVO <- as.integer(Sys.getenv("ALVO", 40))   # tamanho-alvo do ST (palavras); teste de sensibilidade: 30 ou 50
segmentar <- function(par, alvo = ALVO, maxi = round(ALVO * 1.5)) {
  frases <- strsplit(trimws(par), "(?<=[.!?;])\\s+", perl = TRUE)[[1]]
  segs <- character(0); cur <- character(0)
  for (f in frases) {
    w <- strsplit(f, "\\s+")[[1]]; w <- w[w != ""]
    while (length(w) > maxi) {                       # frase longa: corta em vírgula perto do alvo
      cand <- which(grepl(",$", w)); cand <- cand[cand >= alvo - 7 & cand <= min(length(w), maxi)]
      corte <- if (length(cand)) cand[1] else alvo
      if (length(cur)) { segs <- c(segs, paste(cur, collapse = " ")); cur <- character(0) }
      segs <- c(segs, paste(w[1:corte], collapse = " ")); w <- w[-(1:corte)]
    }
    cur <- c(cur, w)
    if (length(cur) >= alvo) { segs <- c(segs, paste(cur, collapse = " ")); cur <- character(0) }
  }
  if (length(cur)) {
    if (length(segs) && length(cur) < alvo / 3) segs[length(segs)] <- paste(segs[length(segs)], paste(cur, collapse = " "))
    else segs <- c(segs, paste(cur, collapse = " "))
  }
  segs
}
linhas <- list(); meta <- NULL; n <- 0; traj <- "nao"
for (ln in trimws(corpus)) {
  if (startsWith(ln, "-*")) { traj <- sub("^-\\*traj_", "", ln); next }   # marcador temático (trajetória profissional)
  if (startsWith(ln, "****")) {
    m <- regmatches(ln, gregexpr("\\*(\\w+?)_(\\w+)", ln, perl = TRUE))[[1]]
    traj <- "nao"
    meta <- setNames(sub("^\\*\\w+?_", "", m, perl = TRUE), sub("^\\*(\\w+?)_.*", "\\1", m, perl = TRUE))
    next
  }
  if (ln == "" || is.null(meta)) next
  for (s in segmentar(ln)) {
    n <- n + 1
    linhas[[n]] <- data.frame(st = sprintf("ST%05d", n), ent = meta[["ent"]], perf = meta[["perf"]],
                              esc = meta[["esc"]], vinc = meta[["vinc"]], sit = meta[["sit"]], traj = traj,
                              n_palavras = length(strsplit(s, "\\s+")[[1]]), texto = s, lemas = tokens(s))
  }
}
st <- do.call(rbind, linhas)
write.csv(st, Sys.getenv("SEGMENTOS", "segmentos.csv"), row.names = FALSE, fileEncoding = "UTF-8")
cat(nrow(st), "segmentos;", sum(st$n_palavras), "palavras\n")
