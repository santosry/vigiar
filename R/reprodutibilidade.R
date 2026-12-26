# Package: vigiar
# Reproducibility assessment: repeated processing, checksum stability,
# snapshot integrity and metadata preservation.

#' Assess reproducibility of processing and snapshots
#'
#' Applies the same processing function repeatedly to the same input and
#' verifies whether the resulting checksums are identical. Optionally
#' checks snapshot integrity and whether metadata attributes are
#' preserved.
#'
#' @param dados Input data frame.
#' @param processador Optional function that receives \code{dados} and
#'   returns a processed data frame. When \code{NULL}, the identity
#'   function is used (verifies checksum determinism only).
#' @param n_repeticoes Number of repeated processing runs (minimum 2).
#' @param snapshot Optional \code{vigiar_snapshot} object to verify.
#' @return A \code{vigiar_reprodutibilidade} object with \code{checksums},
#'   \code{identico}, \code{snapshot_integro}, \code{metadados_preservados}
#'   and \code{status}.
#' @examples
#' res <- vigiar_avaliar_reprodutibilidade(
#'   pm25_rj_sample,
#'   processador = function(x) process_pm25(x, tipo = "anual"),
#'   n_repeticoes = 3
#' )
#' res
#' @export
vigiar_avaliar_reprodutibilidade <- function(dados,
                                             processador = NULL,
                                             n_repeticoes = 3L,
                                             snapshot = NULL) {
  if (!is.data.frame(dados)) {
    stop("'dados' deve ser um data.frame.")
  }
  checkmate::assert_integerish(n_repeticoes, lower = 2, len = 1)
  if (!is.null(processador) && !is.function(processador)) {
    stop("'processador' deve ser uma funcao ou NULL.")
  }
  if (!is.null(snapshot) && !inherits(snapshot, "vigiar_snapshot")) {
    stop("'snapshot' deve ser um vigiar_snapshot.")
  }

  aplicar <- processador %||% identity
  resultados <- vector("list", n_repeticoes)
  checksums <- character(n_repeticoes)

  for (i in seq_len(n_repeticoes)) {
    res <- aplicar(dados)
    if (!is.data.frame(res)) {
      stop("O processador deve retornar um data.frame.")
    }
    resultados[[i]] <- res
    checksums[i] <- vigiar_checksum(res)
  }

  identico <- length(unique(checksums)) == 1L

  metadados_preservados <- NA
  if (!is.null(attr(dados, "vigiar_tabela"))) {
    metadados_preservados <- all(vapply(resultados, function(x) {
      identical(attr(x, "vigiar_tabela"), attr(dados, "vigiar_tabela"))
    }, logical(1)))
  }

  snapshot_integro <- NA
  snapshot_coerente <- NA
  if (!is.null(snapshot)) {
    snapshot_integro <- tryCatch(
      suppressMessages(vigiar_verificar_snapshot(snapshot)),
      error = function(e) FALSE
    )
    snapshot_coerente <- identical(
      vigiar_checksum(snapshot$dados),
      vigiar_checksum(resultados[[1L]])
    )
  }

  status <- if (!identico) {
    "nao_reproduzivel"
  } else if (!is.na(snapshot_integro) && !isTRUE(snapshot_integro)) {
    "nao_reproduzivel"
  } else if (!is.na(snapshot_coerente) && !isTRUE(snapshot_coerente)) {
    "nao_reproduzivel"
  } else if (identical(metadados_preservados, FALSE)) {
    "reproduzivel_com_ressalvas"
  } else if (is.null(processador)) {
    "reproduzivel_com_ressalvas"
  } else {
    "reproduzivel"
  }

  res <- list(
    timestamp = Sys.time(),
    n_repeticoes = as.integer(n_repeticoes),
    checksums = checksums,
    identico = identico,
    snapshot_integro = snapshot_integro,
    snapshot_coerente = snapshot_coerente,
    metadados_preservados = metadados_preservados,
    status = status,
    detalhes = c(
      if (!identico) {
        "Checksums diferiram entre repeticoes."
      } else {
        NULL
      },
      if (identical(metadados_preservados, FALSE)) {
        "Atributos de metadados nao foram preservados pelo processador."
      } else {
        NULL
      },
      if (is.null(processador)) {
        "Sem processador: avaliada apenas a repetibilidade do checksum."
      } else {
        NULL
      }
    )
  )
  class(res) <- "vigiar_reprodutibilidade"
  res
}

#' Print method for reproducibility assessment
#'
#' @param x A \code{vigiar_reprodutibilidade} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' res <- vigiar_avaliar_reprodutibilidade(pm25_rj_sample)
#' print(res)
#' @export
print.vigiar_reprodutibilidade <- function(x, ...) {
  cat(sprintf(
    "Reprodutibilidade: %s (%d repeticoes, checksums identicos: %s)\n",
    x$status, x$n_repeticoes,
    if (isTRUE(x$identico)) "sim" else "nao"
  ))
  if (!is.na(x$snapshot_integro)) {
    cat(sprintf(
      "Snapshot integro: %s | coerente com os dados: %s\n",
      if (isTRUE(x$snapshot_integro)) "sim" else "nao",
      if (isTRUE(x$snapshot_coerente)) "sim" else "nao"
    ))
  }
  if (length(x$detalhes) > 0L) {
    for (d in x$detalhes) cat("  -", d, "\n")
  }
  invisible(x)
}
