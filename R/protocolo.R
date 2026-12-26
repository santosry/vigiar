# Package: vigiar
# Frozen reference protocol for concordance and external validation.

#' Load the frozen concordance protocol
#'
#' Reads the versioned protocol file shipped with the package
#' (\code{inst/extdata/protocolo_concordancia.json}), validates its mandatory
#' fields and returns the protocol together with its SHA-256 checksum. The
#' protocol fixes tables, keys, tolerances, bootstrap settings, exclusion
#' rules and status rules before new comparisons are run.
#'
#' @param caminho Optional path to a protocol JSON file. When \code{NULL}
#'   (default), the protocol shipped with the package is used.
#' @return A \code{vigiar_protocolo} object with \code{protocolo},
#'   \code{caminho}, \code{sha256}, \code{ok} and \code{avisos}.
#' @examples
#' p <- vigiar_protocolo_concordancia()
#' p$protocolo$versao
#' p$sha256
#' @export
vigiar_protocolo_concordancia <- function(caminho = NULL) {
  if (is.null(caminho)) {
    caminho <- system.file(
      "extdata", "protocolo_concordancia.json",
      package = "vigiar", mustWork = TRUE
    )
  }
  if (!is.character(caminho) || length(caminho) != 1L || !file.exists(caminho)) {
    stop("Arquivo de protocolo nao encontrado: ", caminho)
  }
  raw <- readBin(caminho, "raw", n = file.info(caminho)$size)
  sha <- paste(format(openssl::sha256(raw)), collapse = "")
  protocolo <- tryCatch(
    jsonlite::fromJSON(
      rawToChar(raw),
      simplifyVector = FALSE
    ),
    error = function(e) {
      stop("Protocolo JSON invalido: ", conditionMessage(e))
    }
  )

  obrigatorios <- c(
    "versao", "congelado_em", "tabelas", "bootstrap",
    "regras_status", "regras_exclusao"
  )
  faltantes <- setdiff(obrigatorios, names(protocolo))
  if (length(faltantes) > 0L) {
    stop(
      "Protocolo sem campo(s) obrigatorio(s): ",
      paste(faltantes, collapse = ", ")
    )
  }
  if (!is.list(protocolo$tabelas) || length(protocolo$tabelas) == 0L) {
    stop("Protocolo deve definir ao menos uma tabela.")
  }
  for (tab in protocolo$tabelas) {
    for (campo in c("tabela", "indicadores", "chaves", "tolerancia_absoluta")) {
      if (is.null(tab[[campo]])) {
        stop("Tabela do protocolo sem campo obrigatorio: ", campo)
      }
    }
  }
  if (is.null(protocolo$bootstrap$n_reamostragens) ||
        is.null(protocolo$bootstrap$semente)) {
    stop("Protocolo deve conter n_reamostragens e semente do bootstrap.")
  }

  avisos <- character(0)
  tol_path <- system.file(
    "extdata", "tolerancias_indicadores.csv", package = "vigiar"
  )
  if (nzchar(tol_path) && file.exists(tol_path)) {
    tol <- utils::read.csv(tol_path, stringsAsFactors = FALSE)
    indicadores_protocolo <- unique(unlist(lapply(
      protocolo$tabelas, function(x) unlist(x$indicadores)
    )))
    ausentes <- setdiff(indicadores_protocolo, tol$indicador)
    if (length(ausentes) > 0L) {
      avisos <- c(
        avisos,
        paste(
          "Indicador(es) do protocolo sem tolerancia no arquivo:",
          paste(ausentes, collapse = ", ")
        )
      )
    }
  } else {
    avisos <- c(avisos, "Arquivo de tolerancias nao encontrado no pacote.")
  }

  res <- list(
    protocolo = protocolo,
    caminho = caminho,
    sha256 = sha,
    ok = TRUE,
    avisos = avisos
  )
  class(res) <- "vigiar_protocolo"
  res
}

#' Print a frozen concordance protocol
#'
#' @param x A \code{vigiar_protocolo} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' print(vigiar_protocolo_concordancia())
#' @export
print.vigiar_protocolo <- function(x, ...) {
  cat("# Protocolo de concordancia vigiar\n")
  cat(sprintf(
    "Versao: %s | congelado em: %s\n",
    x$protocolo$versao, x$protocolo$congelado_em
  ))
  cat(sprintf("SHA-256: %s\n", x$sha256))
  for (tab in x$protocolo$tabelas) {
    cat(sprintf(
      "  - %s: indicadores=%s; chaves=%s; tolerancia=%s\n",
      tab$tabela,
      paste(unlist(tab$indicadores), collapse = ","),
      paste(unlist(tab$chaves), collapse = ","),
      as.character(tab$tolerancia_absoluta)
    ))
  }
  cat(sprintf(
    "Bootstrap: %s reamostragens | IC %s | semente %s\n",
    as.character(x$protocolo$bootstrap$n_reamostragens),
    as.character(x$protocolo$bootstrap$nivel_confianca),
    as.character(x$protocolo$bootstrap$semente)
  ))
  if (length(x$avisos) > 0L) {
    cat("Avisos:\n")
    for (a in x$avisos) cat("  - ", a, "\n", sep = "")
  }
  invisible(x)
}
