# =============================================================================
# Etapa 4 — matriz de localização de evidências por dimensão do GovEduc
# Marca os ST que mencionam termos de cada dimensão e gera uma planilha para a
# leitura qualitativa. NÃO é classificação automática: é um índice para localizar
# trechos nas entrevistas completas. As colunas em branco são para a pesquisadora.
# Um mesmo segmento pode aparecer em mais de uma dimensão.
# =============================================================================
st <- read.csv("segmentos.csv", encoding = "UTF-8", stringsAsFactors = FALSE)
st <- st[st$traj != "sim", ]
DIM <- list(
  "1. Desenho institucional (papéis, normas, fluxos)" =
    "responsabilidad|atribui[çc]|papel|fun[çc][ãa]o d|termo_de_colabora|termo |diretriz|plano_de_trabalho|fluxo|contrato|regiment|compet[êe]ncia|quem (decide|resolve|faz)|compartilhad",
  "2. Institucionalização das instâncias colegiadas" =
    "colegiado|conselho_escolar|conselhos_escolares|conselho de classe|conselho_de_classe|assembleia|elei[çc][ãa]o|representante|grêmio|gr[êe]mio|caixa_escolar",
  "3. Participação deliberativa e influência nas decisões" =
    "decis[ãa]o|decid|particip|opini[ãa]o|consult|ouvid|escut|sugest|reivindic|imposto|imp[õo]e|de cima pra baixo|bater o p[ée]|questiona|portas fechadas",
  "4. Qualidade deliberativa, registro e accountability" =
    "\\bata\\b|\\batas\\b|registr|prestação_de_contas|presta[çc][ãa]o de contas|transpar[êe]ncia|informa[çc]|devolutiv|acompanh|monitor|relat[óo]rio|comunica|justific"
)
linhas <- list()
for (d in names(DIM)) {
  hit <- grepl(DIM[[d]], tolower(st$texto), perl = TRUE)
  if (!any(hit)) next
  termos <- vapply(regmatches(tolower(st$texto[hit]), gregexpr(DIM[[d]], tolower(st$texto[hit]), perl = TRUE)),
                   function(x) paste(unique(x), collapse = ", "), "")
  linhas[[d]] <- data.frame(dimensao = d, entrevista = paste0("E", st$ent[hit]), perfil = st$perf[hit],
                            escola = st$esc[hit], situacao = st$sit[hit], st = st$st[hit],
                            termos_encontrados = termos, trecho = st$texto[hit],
                            tipo_de_evidencia = "",          # ex.: informação / consulta / influência efetiva (dim. 3)
                            documento_confrontado = "", interpretacao = "", divergencia_ou_contraexemplo = "",
                            stringsAsFactors = FALSE)
}
mat <- do.call(rbind, linhas)
dir.create("matriz_goveduc", showWarnings = FALSE)
write.csv(mat, "matriz_goveduc/matriz_evidencias.csv", row.names = FALSE, fileEncoding = "UTF-8")
cob <- as.data.frame.matrix(table(mat$entrevista, mat$dimensao))
cob <- cbind(entrevista = rownames(cob), cob)
write.csv(cob, "matriz_goveduc/cobertura_dimensao_por_entrevista.csv", row.names = FALSE, fileEncoding = "UTF-8")
print(cob, row.names = FALSE)
cat(nrow(mat), "associações entre segmento e dimensão,", length(unique(mat$st)), "segmentos distintos\n")
# Atenção: a contagem mede só onde aparecem as palavras-chave, não a profundidade do que é dito.
