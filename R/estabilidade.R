# Package: vigiar
# Source-stability monitoring for the VIGIAR Power BI panel.
#
# Classifies observed changes into structural change, content change,
# temporary unavailability, communication failure and semantic change,
# and states whether previous extractions may be compromised.

#' Assess stability of the VIGIAR panel source
#'
#' Compares a live or supplied schema against a schema lock and classifies
#' observed events into: \code{alteracao_estrutural},
#' \code{alteracao_conteudo}, \code{indisponibilidade_temporaria},
#' \code{falha_comunicacao} and \code{mudanca_semantica}. It also informs
#' whether each event may compromise previously extracted data.
#'
#' The function is pure with respect to the package state: it does not
#' modify the active session, schema or lock file.
#'
#' @param lock Path to a schema lock JSON file, or a
#'   \code{vigiar_schema_lock} object. Optional when only \code{status} or
#'   \code{erro} is supplied.
#' @param esquema_atual Optional current schema list. Defaults to the
#'   schema of the active session when available.
#' @param status Optional list as returned by \code{vigiar_status()} with
#'   fields \code{online}, \code{tables_ok}, \code{new_tables} and
#'   \code{missing_tables}.
#' @param erro Optional character string or condition describing a
#'   connection/query failure.
#' @param checksums Optional list with \code{anterior} and \code{atual}
#'   checksums to detect content changes when the schema is unchanged.
#' @return A \code{vigiar_estabilidade_fonte} object with an
#'   \code{eventos} tibble, \code{status_geral},
#'   \code{compromete_extracoes_anteriores} and \code{resumo}.
#' @examples
#' lock <- list(
#'   locked_at = "2026-01-01 00:00:00",
#'   tabelas = c("df_anual"),
#'   esquema = list(
#'     df_anual = list(
#'       ano = list(nome = "ano", tipo = "integer"),
#'       Media_pm25 = list(nome = "Media_pm25", tipo = "numeric")
#'     )
#'   )
#' )
#' class(lock) <- "vigiar_schema_lock"
#' atual <- lock$esquema
#' atual$df_anual$Media_pm25$tipo <- "character"
#' vigiar_estabilidade_fonte(lock = lock, esquema_atual = atual)
#' @export
vigiar_estabilidade_fonte <- function(lock = NULL,
                                      esquema_atual = NULL,
                                      status = NULL,
                                      erro = NULL,
                                      checksums = NULL) {
  sem_argumentos <- is.null(lock) && is.null(esquema_atual) &&
    is.null(status) && is.null(erro) && is.null(checksums)
  if (sem_argumentos) {
    stop(
      "Informe ao menos 'lock'/'esquema_atual', 'status', 'erro' ou 'checksums'."
    )
  }

  if (is.character(lock)) {
    lock <- vigiar_esquema_carregar_lock(lock)
  }
  if (is.null(esquema_atual) && !is.null(.vigiar_env$esquema)) {
    esquema_atual <- .vigiar_env$esquema
  }

  acumulador <- new.env(parent = emptyenv())
  acumulador$eventos <- list()
  add_evento <- function(categoria, tipo, detalhe,
                         compromete = FALSE, severidade = "media") {
    novo <- tibble::tibble(
      categoria = as.character(categoria),
      tipo = as.character(tipo),
      detalhe = as.character(detalhe),
      compromete_extracoes_anteriores = isTRUE(compromete),
      severidade = as.character(severidade)
    )
    acumulador$eventos[[length(acumulador$eventos) + 1L]] <- novo
  }

  # -- Structural comparison ------------------------------------------------
  estrutura_avaliada <- FALSE
  if (!is.null(lock) && !is.null(esquema_atual)) {
    estrutura_avaliada <- TRUE
    live_tables <- names(esquema_atual)
    locked_tables <- as.character(lock$tabelas)

    novas <- setdiff(live_tables, locked_tables)
    removidas <- setdiff(locked_tables, live_tables)

    if (length(novas) > 0L) {
      for (tab in novas) {
        add_evento(
          "alteracao_estrutural", "tabela_adicionada",
          sprintf("Tabela nova no painel: %s", tab),
          compromete = FALSE, severidade = "baixa"
        )
      }
    }
    if (length(removidas) > 0L) {
      for (tab in removidas) {
        add_evento(
          "alteracao_estrutural", "tabela_removida",
          sprintf("Tabela removida do painel: %s", tab),
          compromete = TRUE, severidade = "alta"
        )
      }
    }

    comuns <- intersect(live_tables, locked_tables)
    for (tab in comuns) {
      live_cols <- names(esquema_atual[[tab]])
      lock_esquema_tab <- lock$esquema[[tab]] %||% list()
      lock_cols <- names(lock_esquema_tab)

      adicionadas <- setdiff(live_cols, lock_cols)
      removidas_col <- setdiff(lock_cols, live_cols)

      for (col in adicionadas) {
        add_evento(
          "alteracao_estrutural", "coluna_adicionada",
          sprintf("%s: coluna nova '%s'", tab, col),
          compromete = FALSE, severidade = "baixa"
        )
      }
      for (col in removidas_col) {
        add_evento(
          "alteracao_estrutural", "coluna_removida",
          sprintf("%s: coluna removida '%s'", tab, col),
          compromete = TRUE, severidade = "alta"
        )
      }

      # Possible semantic change: same number of added/removed columns may
      # indicate a rename rather than an actual addition/removal.
      if (length(adicionadas) > 0L && length(adicionadas) == length(removidas_col)) {
        add_evento(
          "mudanca_semantica", "possivel_renomeacao",
          sprintf(
            "%s: possivel renomeacao (%s -> %s); revisar significado das variaveis",
            tab, paste(removidas_col, collapse = ", "),
            paste(adicionadas, collapse = ", ")
          ),
          compromete = TRUE, severidade = "alta"
        )
      }

      for (col in intersect(live_cols, lock_cols)) {
        tipo_live <- esquema_atual[[tab]][[col]]$tipo %||% NA_character_
        tipo_lock <- lock_esquema_tab[[col]]$tipo %||% NA_character_
        if (!identical(tipo_live, tipo_lock)) {
          add_evento(
            "alteracao_estrutural", "tipo_alterado",
            sprintf(
              "%s: coluna '%s' mudou de tipo (%s -> %s)",
              tab, col, tipo_lock, tipo_live
            ),
            compromete = TRUE, severidade = "alta"
          )
        }
      }

      # Geographic / temporal structure markers
      marcadores <- c("ano", "mes", "cod_municipio", "muni", "UF", "sigla_uf")
      perda_marcador <- intersect(
        setdiff(lock_cols, live_cols),
        marcadores
      )
      if (length(perda_marcador) > 0L) {
        add_evento(
          "alteracao_estrutural", "estrutura_temporal_geografica",
          sprintf(
            "%s: coluna(s) de estrutura temporal/geografica ausente(s): %s",
            tab, paste(perda_marcador, collapse = ", ")
          ),
          compromete = TRUE, severidade = "alta"
        )
      }
    }
  }

  # -- Runtime status -------------------------------------------------------
  status_avaliado <- FALSE
  if (!is.null(status)) {
    status_avaliado <- TRUE
    if (!isTRUE(status$online)) {
      tipo_erro <- status$erro_tipo %||% ""
      categoria <- if (identical(tipo_erro, "timeout")) {
        "indisponibilidade_temporaria"
      } else {
        "falha_comunicacao"
      }
      add_evento(
        categoria, "fonte_indisponivel",
        "Dashboard VIGIAR inacessivel ou sem resposta valida.",
        compromete = FALSE, severidade = "media"
      )
    }
    if (isTRUE(status$online) && !isTRUE(status$tables_ok)) {
      add_evento(
        "alteracao_estrutural", "tabelas_alteradas",
        sprintf(
          "Tabelas novas: %s | removidas: %s",
          paste(status$new_tables %||% character(0), collapse = ", "),
          paste(status$missing_tables %||% character(0), collapse = ", ")
        ),
        compromete = length(status$missing_tables %||% character(0)) > 0L,
        severidade = if (length(status$missing_tables %||% character(0)) > 0L) {
          "alta"
        } else {
          "media"
        }
      )
    }
  }

  if (!is.null(erro)) {
    msg <- if (inherits(erro, "condition")) conditionMessage(erro) else as.character(erro)
    categoria <- if (grepl("timeout|tempo esgotado|timed out", msg, ignore.case = TRUE)) {
      "indisponibilidade_temporaria"
    } else if (grepl("403|401|sessao|session|cookie", msg, ignore.case = TRUE)) {
      "falha_comunicacao"
    } else {
      "falha_comunicacao"
    }
    add_evento(
      categoria, "erro_comunicacao", msg,
      compromete = FALSE, severidade = "media"
    )
  }

  # -- Content checksum -----------------------------------------------------
  conteudo_avaliado <- FALSE
  if (!is.null(checksums)) {
    conteudo_avaliado <- TRUE
    anterior <- checksums$anterior %||% NA_character_
    atual <- checksums$atual %||% NA_character_
    if (!identical(anterior, atual)) {
      add_evento(
        "alteracao_conteudo", "checksum_alterado",
        sprintf(
          "Conteudo mudou entre extracoes (%s -> %s).",
          substr(as.character(anterior), 1, 16),
          substr(as.character(atual), 1, 16)
        ),
        compromete = TRUE, severidade = "media"
      )
    }
  }

  eventos <- acumulador$eventos
  eventos_df <- if (length(eventos) == 0L) {
    tibble::tibble(
      categoria = character(0), tipo = character(0), detalhe = character(0),
      compromete_extracoes_anteriores = logical(0), severidade = character(0)
    )
  } else {
    do.call(rbind, eventos)
  }

  tem_comprometimento <- any(eventos_df$compromete_extracoes_anteriores)
  tem_falha <- any(eventos_df$categoria %in% c(
    "falha_comunicacao", "indisponibilidade_temporaria"
  ))
  tem_estrutural <- any(eventos_df$categoria == "alteracao_estrutural")
  tem_conteudo <- any(eventos_df$categoria == "alteracao_conteudo")
  tem_semantica <- any(eventos_df$categoria == "mudanca_semantica")

  status_geral <- if (nrow(eventos_df) == 0L) {
    if (estrutura_avaliada || status_avaliado || conteudo_avaliado) {
      "estavel"
    } else {
      "nao_avaliado"
    }
  } else if (tem_semantica) {
    "mudanca_semantica"
  } else if (tem_estrutural) {
    "mudanca_estrutural"
  } else if (tem_conteudo) {
    "alteracao_conteudo"
  } else if (tem_falha) {
    "indisponivel"
  } else {
    "instavel"
  }

  res <- list(
    timestamp = Sys.time(),
    eventos = eventos_df,
    status_geral = status_geral,
    compromete_extracoes_anteriores = tem_comprometimento,
    resumo = list(
      n_eventos = nrow(eventos_df),
      estrutura_avaliada = estrutura_avaliada,
      status_avaliado = status_avaliado,
      conteudo_avaliado = conteudo_avaliado
    )
  )
  class(res) <- "vigiar_estabilidade_fonte"
  res
}

#' Print method for source stability assessment
#'
#' @param x A \code{vigiar_estabilidade_fonte} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' res <- vigiar_estabilidade_fonte(erro = "timeout ao conectar")
#' print(res)
#' @export
print.vigiar_estabilidade_fonte <- function(x, ...) {
  cat(sprintf(
    "Estabilidade da fonte VIGIAR: %s (%d evento(s))\n",
    x$status_geral, nrow(x$eventos)
  ))
  cat(sprintf(
    "Compromete extracoes anteriores: %s\n",
    if (isTRUE(x$compromete_extracoes_anteriores)) "sim" else "nao"
  ))
  if (nrow(x$eventos) > 0L) {
    for (i in seq_len(nrow(x$eventos))) {
      e <- x$eventos[i, ]
      cat(sprintf(
        "  [%s] %s: %s\n", e$categoria, e$tipo, e$detalhe
      ))
    }
  }
  invisible(x)
}

#' Monitor the source schema against all historical locks
#'
#' Loads every schema lock (\code{*.json}) in \code{locks_dir}, compares the
#' current (or supplied) schema with each lock using
#' \code{vigiar_estabilidade_fonte()} and consolidates events, alerts and a
#' per-lock summary. A change that may compromise previous extractions is
#' flagged in \code{alertas} and makes the overall status
#' \code{"alerta_critico"} when detected against the most recent lock.
#'
#' @param locks_dir Directory containing schema lock JSON files.
#' @param esquema_atual Optional current schema list. Defaults to the schema
#'   of the active session.
#' @param status Optional list returned by \code{vigiar_status()}.
#' @param saida_dir Optional directory to write CSV and JSON outputs.
#' @return A \code{vigiar_monitoramento_esquema} object with
#'   \code{comparacoes}, \code{eventos}, \code{alertas}, \code{status_geral},
#'   \code{lock_mais_recente} and \code{timestamp}.
#' @examples
#' lock_dir <- tempdir()
#' lock <- list(
#'   locked_at = "2026-01-01 00:00:00",
#'   vigiar_version = "0.8.0",
#'   tabelas = c("df_anual"),
#'   esquema = list(df_anual = list(
#'     ano = list(nome = "ano", tipo = "integer")
#'   ))
#' )
#' class(lock) <- "vigiar_schema_lock"
#' jsonlite::write_json(
#'   lock, file.path(lock_dir, "lock.json"),
#'   auto_unbox = TRUE, null = "null", force = TRUE
#' )
#' atual <- list(df_anual = list(ano = list(nome = "ano", tipo = "integer")))
#' vigiar_monitorar_esquema(lock_dir, esquema_atual = atual)
#' @export
vigiar_monitorar_esquema <- function(locks_dir, esquema_atual = NULL,
                                     status = NULL, saida_dir = NULL) {
  if (!is.character(locks_dir) || length(locks_dir) != 1L ||
        !dir.exists(locks_dir)) {
    stop("Diretorio de locks nao encontrado: ", locks_dir)
  }
  if (is.null(esquema_atual) && !is.null(.vigiar_env$esquema)) {
    esquema_atual <- .vigiar_env$esquema
  }
  if (is.null(esquema_atual)) {
    stop("Informe 'esquema_atual' ou conecte-se ao painel antes de monitorar.")
  }
  arquivos <- sort(list.files(
    locks_dir, pattern = "\\.json$", full.names = TRUE
  ))
  if (length(arquivos) == 0L) {
    stop("Nenhum lock JSON encontrado em: ", locks_dir)
  }

  comparacoes <- list()
  eventos <- list()
  locks <- list()
  for (arq in arquivos) {
    lock <- tryCatch(
      vigiar_esquema_carregar_lock(arq),
      error = function(e) NULL
    )
    if (is.null(lock)) next
    estab <- vigiar_estabilidade_fonte(
      lock = lock, esquema_atual = esquema_atual, status = status
    )
    ev <- estab$eventos
    n_comp <- if (nrow(ev) > 0L) sum(ev$compromete_extracoes_anteriores) else 0L
    sev <- if (nrow(ev) > 0L) {
      if (any(ev$severidade == "alta")) "alta" else if (any(ev$severidade == "media")) "media" else "baixa"
    } else {
      "nenhuma"
    }
    comparacoes[[length(comparacoes) + 1L]] <- tibble::tibble(
      arquivo = basename(arq),
      locked_at = as.character(lock$locked_at %||% NA_character_),
      vigiar_version = as.character(lock$vigiar_version %||% NA_character_),
      n_eventos = nrow(ev),
      n_comprometem = as.integer(n_comp),
      status_geral = estab$status_geral,
      compromete_extracoes_anteriores = isTRUE(
        estab$compromete_extracoes_anteriores
      ),
      severidade_maxima = sev
    )
    if (nrow(ev) > 0L) {
      eventos[[length(eventos) + 1L]] <- tibble::tibble(
        arquivo = basename(arq),
        locked_at = as.character(lock$locked_at %||% NA_character_),
        categoria = ev$categoria,
        tipo = ev$tipo,
        detalhe = ev$detalhe,
        compromete_extracoes_anteriores =
          ev$compromete_extracoes_anteriores,
        severidade = ev$severidade
      )
    }
    locks[[length(locks) + 1L]] <- list(
      arquivo = basename(arq), locked_at = as.character(lock$locked_at %||% "")
    )
  }
  if (length(comparacoes) == 0L) {
    stop("Nao foi possivel carregar nenhum lock de esquema.")
  }
  comp_df <- do.call(rbind, comparacoes)
  comp_df <- comp_df[order(comp_df$locked_at, decreasing = TRUE), ]
  ev_df <- if (length(eventos) > 0L) {
    do.call(rbind, eventos)
  } else {
    tibble::tibble(
      arquivo = character(0), locked_at = character(0),
      categoria = character(0), tipo = character(0), detalhe = character(0),
      compromete_extracoes_anteriores = logical(0), severidade = character(0)
    )
  }
  alertas <- ev_df[ev_df$compromete_extracoes_anteriores, , drop = FALSE]
  recente <- comp_df[1L, , drop = FALSE]
  status_geral <- if (recente$n_eventos[1L] == 0L) {
    "estavel"
  } else if (recente$compromete_extracoes_anteriores[1L]) {
    "alerta_critico"
  } else {
    "ressalva"
  }

  res <- list(
    timestamp = Sys.time(),
    locks_dir = locks_dir,
    comparacoes = comp_df,
    eventos = ev_df,
    alertas = alertas,
    status_geral = status_geral,
    lock_mais_recente = recente$arquivo[1L]
  )
  class(res) <- "vigiar_monitoramento_esquema"

  if (!is.null(saida_dir)) {
    dir.create(saida_dir, showWarnings = FALSE, recursive = TRUE)
    utils::write.csv(
      comp_df, file.path(saida_dir, "monitoramento_esquema_comparacoes.csv"),
      row.names = FALSE
    )
    utils::write.csv(
      ev_df, file.path(saida_dir, "monitoramento_esquema_eventos.csv"),
      row.names = FALSE
    )
    utils::write.csv(
      alertas, file.path(saida_dir, "monitoramento_esquema_alertas.csv"),
      row.names = FALSE
    )
    writeLines(
      jsonlite::toJSON(
        list(
          timestamp = format(res$timestamp),
          status_geral = status_geral,
          lock_mais_recente = res$lock_mais_recente,
          n_locks = nrow(comp_df),
          n_eventos = nrow(ev_df),
          n_alertas = nrow(alertas)
        ),
        auto_unbox = TRUE, pretty = TRUE
      ),
      file.path(saida_dir, "monitoramento_esquema_resumo.json")
    )
  }
  res
}

#' Print a schema-monitoring result
#'
#' @param x A \code{vigiar_monitoramento_esquema} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' lock_dir <- tempdir()
#' lock <- list(
#'   locked_at = "2026-01-01 00:00:00",
#'   tabelas = c("df_anual"),
#'   esquema = list(df_anual = list(ano = list(nome = "ano", tipo = "integer")))
#' )
#' class(lock) <- "vigiar_schema_lock"
#' jsonlite::write_json(
#'   lock, file.path(lock_dir, "lock.json"),
#'   auto_unbox = TRUE, null = "null", force = TRUE
#' )
#' m <- vigiar_monitorar_esquema(
#'   lock_dir,
#'   esquema_atual = list(df_anual = list(ano = list(nome = "ano", tipo = "integer")))
#' )
#' print(m)
#' @export
print.vigiar_monitoramento_esquema <- function(x, ...) {
  cat("# Monitoramento de esquema vigiar\n")
  cat(sprintf("Status geral: %s\n", x$status_geral))
  cat(sprintf(
    "Locks: %d | eventos: %d | alertas: %d\n",
    nrow(x$comparacoes), nrow(x$eventos), nrow(x$alertas)
  ))
  if (nrow(x$comparacoes) > 0L) {
    print(x$comparacoes)
  }
  invisible(x)
}
