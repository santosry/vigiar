# Package: vigiar
# Reference bank for independent validation against the original VIGIAR panel.
#
# The reference must come from the panel itself (official export or documented
# manual reading), never from data extracted by the package being validated.

.VIGIAR_REFERENCIA_COLUNAS <- c(
  "id_referencia", "indicador", "tabela_vigiar", "cod_municipio",
  "municipio", "ano", "mes", "valor_painel", "valor_pacote",
  "data_consulta", "filtros", "precisao_numerica", "fonte_referencia",
  "evidencia_documental", "conferente_1", "conferente_2",
  "valor_conferencia_1", "valor_conferencia_2", "observacoes"
)

.VIGIAR_REFERENCIA_OBRIGATORIAS <- c(
  "id_referencia", "indicador", "cod_municipio", "ano", "valor_painel",
  "data_consulta", "filtros", "precisao_numerica", "fonte_referencia",
  "evidencia_documental"
)

#' Create an empty reference template for panel validation
#'
#' Returns a zero-row tibble with the columns required by the reference
#' bank used to validate the package against the original VIGIAR panel.
#' The template is intentionally empty: reference values must be obtained
#' independently from the panel, never generated from the package itself.
#'
#' @return A zero-row tibble with the reference-bank columns.
#' @examples
#' vigiar_referencia_modelo()
#' @export
vigiar_referencia_modelo <- function() {
  tibble::tibble(
    id_referencia = character(0),
    indicador = character(0),
    tabela_vigiar = character(0),
    cod_municipio = integer(0),
    municipio = character(0),
    ano = integer(0),
    mes = integer(0),
    valor_painel = numeric(0),
    valor_pacote = numeric(0),
    data_consulta = character(0),
    filtros = character(0),
    precisao_numerica = numeric(0),
    fonte_referencia = character(0),
    evidencia_documental = character(0),
    conferente_1 = character(0),
    conferente_2 = character(0),
    valor_conferencia_1 = numeric(0),
    valor_conferencia_2 = numeric(0),
    observacoes = character(0)
  )
}

#' Validate a reference-bank table
#'
#' Checks required columns, missing values, numeric precision, temporal
#' plausibility, duplicate identifiers and the presence of documentary
#' evidence. The function reports issues without modifying the data.
#'
#' @param referencia A data frame with reference observations.
#' @param exigir_dupla If \code{TRUE}, also requires double independent
#'   entry (\code{conferente_1}, \code{conferente_2},
#'   \code{valor_conferencia_1} and \code{valor_conferencia_2}).
#' @return A \code{vigiar_referencia_validacao} object with \code{ok},
#'   \code{issues} and \code{n_registros}.
#' @examples
#' ref <- vigiar_referencia_modelo()
#' ref <- tibble::add_row(
#'   ref,
#'   id_referencia = "R001", indicador = "pm25_media_anual",
#'   tabela_vigiar = "df_anual", cod_municipio = 330455L,
#'   municipio = "Rio de Janeiro", ano = 2022L,
#'   valor_painel = 12.3, data_consulta = "2026-12-01",
#'   filtros = "UF=RJ; ano=2022", precisao_numerica = 0.1,
#'   fonte_referencia = "exportação oficial do painel",
#'   evidencia_documental = "evidencias/painel_2026-12-01.png"
#' )
#' vigiar_referencia_validar(ref)
#' @export
vigiar_referencia_validar <- function(referencia, exigir_dupla = FALSE) {
  if (!is.data.frame(referencia)) {
    stop("'referencia' deve ser um data.frame.")
  }

  acumulador <- new.env(parent = emptyenv())
  acumulador$issues <- list()
  add_issue <- function(linha, campo, problema) {
    novo <- tibble::tibble(
      linha = as.integer(linha),
      campo = as.character(campo),
      problema = as.character(problema)
    )
    acumulador$issues[[length(acumulador$issues) + 1L]] <- novo
  }

  faltantes <- setdiff(.VIGIAR_REFERENCIA_COLUNAS, names(referencia))
  if (length(faltantes) > 0L) {
    falhas <- tibble::tibble(
      linha = rep(NA_integer_, length(faltantes)),
      campo = faltantes,
      problema = rep("Coluna obrigatoria ausente", length(faltantes))
    )
    res <- list(
      ok = FALSE,
      n_registros = nrow(referencia),
      issues = falhas
    )
    class(res) <- "vigiar_referencia_validacao"
    return(res)
  }

  if (nrow(referencia) == 0L) {
    add_issue(NA_integer_, "(tabela)", "Referencia vazia (0 registros)")
  }

  obrigatorias <- .VIGIAR_REFERENCIA_OBRIGATORIAS
  if (isTRUE(exigir_dupla)) {
    obrigatorias <- c(
      obrigatorias, "conferente_1", "conferente_2",
      "valor_conferencia_1", "valor_conferencia_2"
    )
  }

  for (campo in obrigatorias) {
    if (!campo %in% names(referencia)) {
      add_issue(NA_integer_, campo, "Coluna exigida nao presente")
      next
    }
    valores <- referencia[[campo]]
    vazios <- is.na(valores) | (is.character(valores) & !nzchar(trimws(valores)))
    if (any(vazios)) {
      for (i in which(vazios)) {
        add_issue(i, campo, "Valor obrigatorio ausente")
      }
    }
  }

  if (nrow(referencia) > 0L) {
    painel <- suppressWarnings(as.numeric(referencia$valor_painel))
    if (any(is.na(painel) & !is.na(referencia$valor_painel))) {
      add_issue(NA_integer_, "valor_painel", "Valor do painel nao numerico")
    }

    precisao <- suppressWarnings(as.numeric(referencia$precisao_numerica))
    if (any(is.na(precisao) | precisao <= 0, na.rm = TRUE)) {
      add_issue(
        NA_integer_, "precisao_numerica",
        "Precisao numerica deve ser numerica e positiva"
      )
    }

    ano_chr <- trimws(as.character(referencia$ano))
    ano_atual <- as.integer(format(Sys.Date(), "%Y"))
    anos <- suppressWarnings(as.integer(ano_chr))
    periodo <- grepl("^[0-9]{4}-[0-9]{4}$", ano_chr)
    if (any(periodo)) {
      partes <- strsplit(ano_chr[periodo], "-", fixed = TRUE)
      inicio <- vapply(partes, function(x) as.integer(x[1]), integer(1))
      fim <- vapply(partes, function(x) as.integer(x[2]), integer(1))
      anos[periodo] <- ifelse(
        !is.na(inicio) & !is.na(fim) & fim >= inicio,
        ifelse(fim <= ano_atual, inicio, NA_integer_),
        NA_integer_
      )
    }
    if (any(is.na(anos) | anos < 2000L | anos > ano_atual, na.rm = TRUE)) {
      add_issue(NA_integer_, "ano", "Ano fora do intervalo plausivel")
    }

    if ("mes" %in% names(referencia)) {
      meses <- suppressWarnings(as.integer(referencia$mes))
      invalidos <- !is.na(meses) & (meses < 1L | meses > 12L)
      if (any(invalidos)) {
        add_issue(NA_integer_, "mes", "Mes fora do intervalo 1-12")
      }
    }

    if (anyDuplicated(referencia$id_referencia) > 0L) {
      add_issue(
        NA_integer_, "id_referencia",
        "Identificadores de referencia duplicados"
      )
    }

    evidencia <- referencia$evidencia_documental
    if (any(is.na(evidencia) | !nzchar(trimws(as.character(evidencia))))) {
      add_issue(
        NA_integer_, "evidencia_documental",
        "Evidencia documental da consulta obrigatoria"
      )
    }
  }

  issues <- acumulador$issues
  issues_df <- if (length(issues) == 0L) {
    tibble::tibble(
      linha = integer(0), campo = character(0), problema = character(0)
    )
  } else {
    do.call(rbind, issues)
  }

  res <- list(
    ok = nrow(issues_df) == 0L,
    n_registros = nrow(referencia),
    issues = issues_df
  )
  class(res) <- "vigiar_referencia_validacao"
  res
}

#' Print method for reference validation
#'
#' @param x A \code{vigiar_referencia_validacao} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' print(vigiar_referencia_validar(vigiar_referencia_modelo()))
#' @export
print.vigiar_referencia_validacao <- function(x, ...) {
  cat(sprintf(
    "Validacao da referencia: %s (%d registro(s), %d problema(s))\n",
    if (isTRUE(x$ok)) "OK" else "FAIL",
    x$n_registros, nrow(x$issues)
  ))
  if (nrow(x$issues) > 0L) {
    print(x$issues)
  }
  invisible(x)
}

#' Save a validated reference table and preserve documentary evidence
#'
#' Writes the reference table to CSV after validating it and, optionally,
#' copies the original evidence files (for example, a CSV exported from the
#' panel or a screenshot/PDF) to an \code{evidencias/} directory next to the
#' reference file, recording SHA-256 hashes in a manifest.
#'
#' @param referencia Reference table.
#' @param caminho Path to the output CSV file.
#' @param arquivos_evidencia Optional character vector of evidence file paths.
#' @param sobrescrever If \code{FALSE}, errors if the reference file exists.
#' @return Invisibly, a list with the reference path and manifest path.
#' @examples
#' ref <- vigiar_referencia_modelo()
#' ref <- tibble::add_row(
#'   ref,
#'   id_referencia = "R001", indicador = "pm25_media_anual",
#'   cod_municipio = 330455L, ano = 2022L, valor_painel = 12.3,
#'   data_consulta = "2026-12-01", filtros = "UF=RJ",
#'   precisao_numerica = 0.1, fonte_referencia = "exportação do painel",
#'   evidencia_documental = "consulta_01.csv"
#' )
#' vigiar_referencia_salvar(ref, tempfile(fileext = ".csv"))
#' @export
vigiar_referencia_salvar <- function(referencia, caminho,
                                     arquivos_evidencia = NULL,
                                     sobrescrever = FALSE) {
  validacao <- vigiar_referencia_validar(referencia)
  if (!validacao$ok) {
    stop(
      "Referencia invalida: ",
      paste(validacao$issues$problema, collapse = "; ")
    )
  }
  if (file.exists(caminho) && !sobrescrever) {
    stop("Arquivo ja existe: ", caminho, ". Use sobrescrever = TRUE.")
  }

  dir.create(dirname(caminho), showWarnings = FALSE, recursive = TRUE)
  utils::write.csv(
    referencia, caminho,
    row.names = FALSE, na = "", fileEncoding = "UTF-8"
  )

  manifesto <- NULL
  if (!is.null(arquivos_evidencia)) {
    evidencias_invalidas <- !is.character(arquivos_evidencia) ||
      any(!file.exists(arquivos_evidencia))
    if (evidencias_invalidas) {
      stop("Todos os arquivos de evidencia devem existir.")
    }
    ev_dir <- file.path(dirname(caminho), "evidencias")
    dir.create(ev_dir, showWarnings = FALSE, recursive = TRUE)
    linhas <- lapply(arquivos_evidencia, function(orig) {
      destino <- file.path(ev_dir, basename(orig))
      mesmo_arquivo <- normalizePath(orig, winslash = "/", mustWork = FALSE) ==
        normalizePath(destino, winslash = "/", mustWork = FALSE)
      if (!mesmo_arquivo && !file.copy(orig, destino, overwrite = TRUE)) {
        stop("Falha ao copiar evidencia: ", orig)
      }
      raw_file <- readBin(destino, "raw", n = file.info(destino)$size)
      tibble::tibble(
        arquivo_original = basename(orig),
        arquivo_armazenado = file.path("evidencias", basename(orig)),
        sha256 = paste(format(openssl::sha256(raw_file)), collapse = ""),
        registrado_em = format(Sys.time(), "%Y-%m-%d %H:%M:%S")
      )
    })
    manifesto <- do.call(rbind, linhas)
    manifesto_path <- file.path(dirname(caminho), "evidencias_manifesto.csv")
    utils::write.csv(
      manifesto, manifesto_path,
      row.names = FALSE, fileEncoding = "UTF-8"
    )
  } else {
    manifesto_path <- NULL
  }

  invisible(list(
    referencia = caminho,
    manifesto = manifesto_path,
    n_registros = nrow(referencia)
  ))
}

#' Read a reference table from CSV
#'
#' @param caminho Path to the reference CSV.
#' @param validar If \code{TRUE}, validates the table and warns on issues.
#' @return A tibble with the reference observations.
#' @examples
#' caminho <- tempfile(fileext = ".csv")
#' ref <- vigiar_referencia_modelo()
#' utils::write.csv(ref, caminho, row.names = FALSE)
#' vigiar_referencia_ler(caminho, validar = FALSE)
#' @export
vigiar_referencia_ler <- function(caminho, validar = TRUE) {
  if (!file.exists(caminho)) {
    stop("Arquivo de referencia nao encontrado: ", caminho)
  }
  ref <- utils::read.csv(
    caminho,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    encoding = "UTF-8"
  )
  ref <- tibble::as_tibble(ref)
  if (isTRUE(validar)) {
    v <- vigiar_referencia_validar(ref)
    if (!v$ok) {
      warning(
        "Referencia com ", nrow(v$issues), " problema(s) de validacao."
      )
    }
  }
  ref
}

#' Check independent double entry of reference values
#'
#' Compares two independent readings/entries of the same panel values.
#' When \code{segunda} is \code{NULL}, the function uses the columns
#' \code{valor_conferencia_1} and \code{valor_conferencia_2} already
#' present in \code{referencia}.
#'
#' @param referencia Reference table (first entry).
#' @param segunda Optional second-entry table with \code{id_referencia} and
#'   the panel value column (\code{valor_painel} or
#'   \code{valor_conferencia_2}).
#' @param tolerancia Tolerance for considering two readings concordant. If
#'   \code{NULL}, the maximum \code{precisao_numerica} in the reference is used.
#' @return A \code{vigiar_conferencia} object with \code{tabela},
#'   \code{n}, \code{n_divergentes} and \code{status}.
#' @examples
#' ref <- vigiar_referencia_modelo()
#' ref <- tibble::add_row(
#'   ref,
#'   id_referencia = "R001", indicador = "pm25_media_anual",
#'   cod_municipio = 330455L, ano = 2022L, valor_painel = 12.3,
#'   data_consulta = "2026-12-01", filtros = "UF=RJ",
#'   precisao_numerica = 0.1, fonte_referencia = "exportação do painel",
#'   evidencia_documental = "consulta_01.csv",
#'   conferente_1 = "A", conferente_2 = "B",
#'   valor_conferencia_1 = 12.3, valor_conferencia_2 = 12.3
#' )
#' vigiar_referencia_conferir(ref)
#' @export
vigiar_referencia_conferir <- function(referencia, segunda = NULL,
                                       tolerancia = NULL) {
  if (!is.data.frame(referencia)) {
    stop("'referencia' deve ser um data.frame.")
  }
  if (is.null(tolerancia)) {
    tolerancia <- if ("precisao_numerica" %in% names(referencia)) {
      max(as.numeric(referencia$precisao_numerica), na.rm = TRUE)
    } else {
      0.01
    }
    if (!is.finite(tolerancia)) tolerancia <- 0.01
  }
  checkmate::assert_number(tolerancia, lower = 0)

  if (is.null(segunda)) {
    tem_colunas_conf <- all(
      c("valor_conferencia_1", "valor_conferencia_2") %in% names(referencia)
    )
    if (!tem_colunas_conf) {
      stop(
        "Informe 'segunda' ou inclua valor_conferencia_1 e ",
        "valor_conferencia_2 na referencia."
      )
    }
    tab <- tibble::tibble(
      id_referencia = referencia$id_referencia,
      primeira = as.numeric(referencia$valor_conferencia_1),
      segunda = as.numeric(referencia$valor_conferencia_2)
    )
  } else {
    if (!is.data.frame(segunda)) {
      stop("'segunda' deve ser um data.frame.")
    }
    col_segunda <- intersect(
      c("valor_painel", "valor_conferencia_2", "valor"), names(segunda)
    )[1]
    if (is.na(col_segunda)) {
      stop("A segunda conferencia precisa de uma coluna de valor.")
    }
    chave <- intersect("id_referencia", names(segunda))
    if (length(chave) == 0L) {
      stop("A segunda conferencia precisa da coluna id_referencia.")
    }
    tab <- merge(
      tibble::tibble(
        id_referencia = referencia$id_referencia,
        primeira = as.numeric(referencia$valor_painel)
      ),
      tibble::tibble(
        id_referencia = segunda$id_referencia,
        segunda = as.numeric(segunda[[col_segunda]])
      ),
      by = "id_referencia", all = FALSE
    )
  }

  tab$diferenca <- abs(tab$primeira - tab$segunda)
  tab$concordante <- !is.na(tab$diferenca) & tab$diferenca <= tolerancia
  n_div <- sum(!tab$concordante)

  res <- list(
    tabela = tab,
    n = nrow(tab),
    n_divergentes = n_div,
    tolerancia = tolerancia,
    status = if (n_div == 0L) "concordante" else "divergente"
  )
  class(res) <- "vigiar_conferencia"
  res
}

#' Print method for double-entry conference
#'
#' @param x A \code{vigiar_conferencia} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' print(vigiar_referencia_conferir(vigiar_referencia_modelo()))
#' @export
print.vigiar_conferencia <- function(x, ...) {
  cat(sprintf(
    "Conferencia independente: %s (%d pares, %d divergente(s), tolerancia %s)\n",
    x$status, x$n, x$n_divergentes, x$tolerancia
  ))
  invisible(x)
}

#' Register a validation run in the comparison history
#'
#' Appends a compact summary of a concordance or complete validation
#' object to a CSV history file, preserving the audit trail of comparisons
#' over time.
#'
#' @param resultado A \code{vigiar_concordancia} or
#'   \code{vigiar_validacao} object.
#' @param caminho Path to the history CSV file.
#' @return Invisibly, the path written.
#' @examples
#' ref <- as.data.frame(pm25_rj_sample)
#' conc <- vigiar_concordancia(pm25_rj_sample, ref)
#' hist_path <- tempfile(fileext = ".csv")
#' vigiar_registrar_historico(conc, hist_path)
#' @export
vigiar_registrar_historico <- function(resultado, caminho) {
  agora <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  versao <- as.character(utils::packageVersion("vigiar"))

  if (inherits(resultado, "vigiar_concordancia")) {
    row <- tibble::tibble(
      data_execucao = agora,
      vigiar_version = versao,
      tipo_resultado = "concordancia",
      n_comparaveis = resultado$n_comparaveis,
      mae = resultado$metricas$mae,
      rmse = resultado$metricas$rmse,
      vies = resultado$metricas$vies,
      concordancia_pct = resultado$metricas$concordancia_pct,
      status = resultado$status,
      checksum_dados = NA_character_
    )
  } else if (inherits(resultado, "vigiar_validacao")) {
    comps <- resultado$componentes
    conc <- comps[comps$componente == "concordancia", , drop = FALSE]
    repro <- comps[comps$componente == "reprodutibilidade", , drop = FALSE]
    row <- tibble::tibble(
      data_execucao = agora,
      vigiar_version = versao,
      tipo_resultado = "validacao_completa",
      n_comparaveis = if ("n_comparaveis" %in% names(conc)) {
        conc$n_comparaveis[1]
      } else {
        NA_integer_
      },
      mae = NA_real_,
      rmse = NA_real_,
      vies = NA_real_,
      concordancia_pct = NA_real_,
      status = paste0(
        resultado$status_geral,
        " | concordancia=", conc$status[1],
        " | reprodutibilidade=", repro$status[1]
      ),
      checksum_dados = resultado$checksum_dados
    )
  } else {
    stop("Objeto nao suportado: use vigiar_concordancia ou vigiar_validacao.")
  }

  dir.create(dirname(caminho), showWarnings = FALSE, recursive = TRUE)
  if (file.exists(caminho)) {
    utils::write.table(
      row, caminho,
      sep = ",", row.names = FALSE, col.names = FALSE,
      append = TRUE, quote = TRUE
    )
  } else {
    utils::write.csv(row, caminho, row.names = FALSE)
  }
  invisible(caminho)
}
