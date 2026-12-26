# Package: vigiar
# Consolidated validation report: structural integrity, completeness,
# geographic/temporal consistency, agreement and reproducibility.

.VIGIAR_STATUS_VALIDACAO <- c(
  aprovado = "Aprovado",
  ressalvas = "Aprovado com ressalvas",
  reprovado = "Reprovado",
  nao_avaliado = "N\u00e3o avaliado"
)

.vigiar_html_escape <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub("\"", "&quot;", x, fixed = TRUE)
  x
}

.vigiar_html_tabela <- function(df) {
  if (is.null(df) || nrow(df) == 0L) {
    return("<p><em>Nenhum registro.</em></p>")
  }
  cab <- paste0(
    "<tr>",
    paste0("<th>", .vigiar_html_escape(names(df)), "</th>", collapse = ""),
    "</tr>"
  )
  linhas <- vapply(seq_len(nrow(df)), function(i) {
    celulas <- vapply(df[i, , drop = FALSE], function(v) {
      paste0("<td>", .vigiar_html_escape(v), "</td>")
    }, character(1))
    paste0("<tr>", paste(celulas, collapse = ""), "</tr>")
  }, character(1))
  paste0(
    "<table><thead>", cab, "</thead><tbody>",
    paste(linhas, collapse = ""),
    "</tbody></table>"
  )
}

.vigiar_status_de_concordancia <- function(conc) {
  if (is.null(conc)) {
    return(.VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]])
  }
  switch(conc$status,
    identico = .VIGIAR_STATUS_VALIDACAO[["aprovado"]],
    concordante = .VIGIAR_STATUS_VALIDACAO[["aprovado"]],
    divergente = .VIGIAR_STATUS_VALIDACAO[["reprovado"]],
    sem_dados = .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
    .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]]
  )
}

#' Run a consolidated validation report
#'
#' Combines structural integrity, completeness, geographic and temporal
#' consistency, numerical agreement against an independent reference and
#' reproducibility into a single report. Components that were not actually
#' tested are explicitly marked as \code{"Não avaliado"} and are never
#' treated as approved.
#'
#' @param dados Data frame to validate.
#' @param tabela Table name (defaults to the \code{vigiar_tabela} attribute).
#' @param escopo Geographic scope: \code{"rj"}, \code{"uf"} or
#'   \code{"nacional"}.
#' @param referencia Optional independent reference data frame from the
#'   original VIGIAR panel.
#' @param concordancia Optional pre-computed \code{vigiar_concordancia}
#'   object.
#' @param reprodutibilidade Optional pre-computed
#'   \code{vigiar_reprodutibilidade} object.
#' @param estabilidade Optional \code{vigiar_estabilidade_fonte} object.
#' @param processador Optional processing function used to assess
#'   reproducibility.
#' @param n_repeticoes Number of repeated processing runs.
#' @param chaves Key columns passed to \code{vigiar_concordancia()}.
#' @param col_valor_pacote Value column in \code{dados}.
#' @param col_valor_painel Value column in \code{referencia}.
#' @param tolerancia Absolute tolerance for numerical agreement.
#' @param limiares Optional thresholds for classification agreement.
#' @param n_bootstrap Number of bootstrap resamples passed to
#'   \code{vigiar_concordancia()}. Default: 0 (disabled).
#' @param conf_level Confidence level for bootstrap and Wilson intervals.
#' @param seed Optional seed for the bootstrap resampling.
#' @param saida_html Optional path to write a self-contained HTML report.
#' @param saida_dir Optional directory to export component tables (CSV) and
#'   a JSON summary.
#' @return A \code{vigiar_validacao} object.
#' @examples
#' val <- vigiar_validacao_completa(pm25_rj_sample, escopo = "rj")
#' val$status_geral
#' print(val)
#' @export
vigiar_validacao_completa <- function(dados,
                                      tabela = NULL,
                                      escopo = c("rj", "uf", "nacional"),
                                      referencia = NULL,
                                      concordancia = NULL,
                                      reprodutibilidade = NULL,
                                      estabilidade = NULL,
                                      processador = NULL,
                                      n_repeticoes = 3L,
                                      chaves = NULL,
                                      col_valor_pacote = NULL,
                                      col_valor_painel = NULL,
                                      tolerancia = 0.01,
                                      limiares = NULL,
                                      n_bootstrap = 0L,
                                      conf_level = 0.95,
                                      seed = NULL,
                                      saida_html = NULL,
                                      saida_dir = NULL) {
  if (!is.data.frame(dados)) {
    stop("'dados' deve ser um data.frame.")
  }
  escopo <- match.arg(escopo)
  tabela <- tabela %||% attr(dados, "vigiar_tabela") %||% "desconhecida"

  acumulador <- new.env(parent = emptyenv())
  acumulador$componentes <- list()
  add_comp <- function(componente, status, detalhes,
                       n_comparaveis = NA_integer_) {
    novo <- tibble::tibble(
      componente = as.character(componente),
      status = as.character(status),
      detalhes = paste(as.character(detalhes), collapse = " | "),
      n_comparaveis = as.integer(n_comparaveis)
    )
    acumulador$componentes[[length(acumulador$componentes) + 1L]] <- novo
  }

  audit <- tryCatch(
    vigiar_auditar(dados, tabela = tabela, verbose = FALSE),
    error = function(e) NULL
  )
  if (is.null(audit)) {
    add_comp(
      "integridade_estrutural",
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
      "Nao foi possivel executar a auditoria estrutural."
    )
  } else {
    ok_units <- isTRUE(audit$units$ok)
    missing_cols <- audit$schema$missing_cols %||% character(0)
    extra_cols <- audit$schema$extra_cols %||% character(0)
    na_pct_estrut <- audit$schema$na_pct %||% 0
    problemas_graves <- !ok_units ||
      length(extra_cols) > 0 ||
      audit$schema$n_rows == 0 ||
      audit$schema$n_dup > 0 ||
      na_pct_estrut > 20
    detalhes <- c(audit$schema$details, audit$units$details)
    status_estrutural <- if (problemas_graves) {
      .VIGIAR_STATUS_VALIDACAO[["reprovado"]]
    } else if (length(missing_cols) > 0) {
      .VIGIAR_STATUS_VALIDACAO[["ressalvas"]]
    } else {
      .VIGIAR_STATUS_VALIDACAO[["aprovado"]]
    }
    add_comp(
      "integridade_estrutural", status_estrutural,
      if (length(detalhes) == 0L) {
        sprintf(
          "Schema e unidades OK (%d linhas, %d colunas, %d duplicadas).",
          audit$schema$n_rows, audit$schema$n_cols, audit$schema$n_dup
        )
      } else {
        detalhes
      }
    )

    na_pct <- audit$schema$na_pct %||% NA_real_
    status_completude <- if (is.na(na_pct)) {
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]]
    } else if (na_pct == 0) {
      .VIGIAR_STATUS_VALIDACAO[["aprovado"]]
    } else if (na_pct <= 20) {
      .VIGIAR_STATUS_VALIDACAO[["ressalvas"]]
    } else {
      .VIGIAR_STATUS_VALIDACAO[["reprovado"]]
    }
    add_comp(
      "completude", status_completude,
      sprintf(
        "%d valores ausentes (%.2f%% dos campos).",
        audit$schema$na_total, na_pct
      )
    )

    tem_muni <- !is.null(audit$ibge$n_total)
    if (!tem_muni) {
      add_comp(
        "consistencia_geografica",
        .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
        "Sem coluna de codigo municipal reconhecida."
      )
    } else if (!isTRUE(audit$ibge$ok)) {
      add_comp(
        "consistencia_geografica",
        .VIGIAR_STATUS_VALIDACAO[["reprovado"]],
        sprintf(
          "%d de %d codigos IBGE invalidos.",
          audit$ibge$n_invalidos, audit$ibge$n_total
        )
      )
    } else if (escopo == "rj") {
      col_muni <- intersect(
        c(
          "cod_municipio", "muni", "id_muni", "ID_MUNI",
          "codigo_ibge", "cod_ibge", "codigo_municipio", "MUN_COD"
        ),
        names(dados)
      )[1]
      codigos <- unique(as.integer(dados[[col_muni]]))
      codigos <- codigos[!is.na(codigos)]
      rj_codes <- vigiar_rj_municipios()$codigo_ibge
      n_presentes <- length(intersect(codigos, rj_codes))
      status_geo <- if (n_presentes >= 92L) {
        .VIGIAR_STATUS_VALIDACAO[["aprovado"]]
      } else {
        .VIGIAR_STATUS_VALIDACAO[["ressalvas"]]
      }
      add_comp(
        "consistencia_geografica", status_geo,
        sprintf(
          "%d/92 municipios do RJ presentes; %d codigos IBGE validos.",
          n_presentes, audit$ibge$n_validos
        )
      )
    } else {
      add_comp(
        "consistencia_geografica",
        .VIGIAR_STATUS_VALIDACAO[["aprovado"]],
        sprintf(
          "%d codigos IBGE validos (escopo %s).",
          audit$ibge$n_validos, escopo
        )
      )
    }

    tem_tempo <- any(c("ano", "mes") %in% names(dados))
    if (!tem_tempo) {
      add_comp(
        "consistencia_temporal",
        .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
        "Sem colunas temporais (ano/mes) reconhecidas."
      )
    } else if (isTRUE(audit$temporal$ok)) {
      add_comp(
        "consistencia_temporal",
        .VIGIAR_STATUS_VALIDACAO[["aprovado"]],
        sprintf("Faixa de anos: %s.", audit$temporal$faixa_anos)
      )
    } else {
      add_comp(
        "consistencia_temporal",
        .VIGIAR_STATUS_VALIDACAO[["reprovado"]],
        audit$temporal$details
      )
    }
  }

  # Agreement component
  if (is.null(concordancia) && !is.null(referencia)) {
    concordancia <- tryCatch(
      vigiar_concordancia(
        dados, referencia,
        chaves = chaves,
        col_valor_pacote = col_valor_pacote,
        col_valor_painel = col_valor_painel,
        tolerancia = tolerancia,
        limiares = limiares,
        n_bootstrap = n_bootstrap,
        conf_level = conf_level,
        seed = seed
      ),
      error = function(e) e
    )
  }

  conc_ok <- inherits(concordancia, "vigiar_concordancia")
  if (inherits(concordancia, "error")) {
    add_comp(
      "concordancia",
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
      paste("Nao foi possivel avaliar a concordancia:", conditionMessage(concordancia))
    )
    concordancia <- NULL
  } else if (!conc_ok) {
    add_comp(
      "concordancia",
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
      "Nenhuma referencia independente fornecida; componente nao avaliado."
    )
    concordancia <- NULL
  } else {
    m <- concordancia$metricas
    detalhe_conc <- if (concordancia$tipo == "numerico") {
      sprintf(
        "n=%d; vies=%.4f; MAE=%.4f; RMSE=%.4f; concordancia=%.2f%% (tolerancia=%s); status=%s",
        concordancia$n_comparaveis, m$vies, m$mae, m$rmse,
        m$concordancia_pct, concordancia$tolerancia, concordancia$status
      )
    } else {
      sprintf(
        "n=%d; concordancia exata=%.2f%%; kappa=%.4f; status=%s",
        concordancia$n_comparaveis, m$concordancia_exata_pct,
        m$kappa, concordancia$status
      )
    }
    add_comp(
      "concordancia",
      .vigiar_status_de_concordancia(concordancia),
      detalhe_conc,
      n_comparaveis = concordancia$n_comparaveis
    )
  }

  # Reproducibility component
  if (is.null(reprodutibilidade)) {
    reprodutibilidade <- vigiar_avaliar_reprodutibilidade(
      dados,
      processador = processador,
      n_repeticoes = n_repeticoes
    )
  }
  if (!inherits(reprodutibilidade, "vigiar_reprodutibilidade")) {
    add_comp(
      "reprodutibilidade",
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
      "Objeto de reprodutibilidade invalido ou nao avaliado."
    )
    reprodutibilidade <- NULL
  } else {
    status_repro <- switch(reprodutibilidade$status,
      reproduzivel = .VIGIAR_STATUS_VALIDACAO[["aprovado"]],
      reproduzivel_com_ressalvas = .VIGIAR_STATUS_VALIDACAO[["ressalvas"]],
      nao_reproduzivel = .VIGIAR_STATUS_VALIDACAO[["reprovado"]],
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]]
    )
    detalhe_repro <- sprintf(
      "status=%s; %d repeticoes; checksums identicos=%s%s",
      reprodutibilidade$status, reprodutibilidade$n_repeticoes,
      if (isTRUE(reprodutibilidade$identico)) "sim" else "nao",
      if (length(reprodutibilidade$detalhes) > 0L) {
        paste0("; ", paste(reprodutibilidade$detalhes, collapse = " | "))
      } else {
        ""
      }
    )
    add_comp("reprodutibilidade", status_repro, detalhe_repro)
  }

  # Source stability component (optional)
  if (is.null(estabilidade)) {
    add_comp(
      "estabilidade_fonte",
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
      "Estabilidade da fonte nao avaliada nesta execucao."
    )
  } else if (!inherits(estabilidade, "vigiar_estabilidade_fonte")) {
    add_comp(
      "estabilidade_fonte",
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]],
      "Objeto de estabilidade invalido ou nao avaliado."
    )
    estabilidade <- NULL
  } else {
    status_estab <- if (estabilidade$status_geral == "estavel") {
      .VIGIAR_STATUS_VALIDACAO[["aprovado"]]
    } else if (estabilidade$status_geral == "indisponivel") {
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]]
    } else if (isTRUE(estabilidade$compromete_extracoes_anteriores)) {
      .VIGIAR_STATUS_VALIDACAO[["reprovado"]]
    } else {
      .VIGIAR_STATUS_VALIDACAO[["ressalvas"]]
    }
    add_comp(
      "estabilidade_fonte", status_estab,
      sprintf(
        "status=%s; %d evento(s); compromete extracoes anteriores=%s",
        estabilidade$status_geral, nrow(estabilidade$eventos),
        if (isTRUE(estabilidade$compromete_extracoes_anteriores)) "sim" else "nao"
      )
    )
  }

  componentes_df <- do.call(rbind, acumulador$componentes)
  problemas <- tibble::as_tibble(
    componentes_df[
      componentes_df$status != .VIGIAR_STATUS_VALIDACAO[["aprovado"]],
      c("componente", "status", "detalhes"),
      drop = FALSE
    ]
  )

  tem_status <- function(s) any(componentes_df$status == s)
  status_geral <- if (tem_status(.VIGIAR_STATUS_VALIDACAO[["reprovado"]])) {
    .VIGIAR_STATUS_VALIDACAO[["reprovado"]]
  } else if (tem_status(.VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]])) {
    if (tem_status(.VIGIAR_STATUS_VALIDACAO[["aprovado"]])) {
      .VIGIAR_STATUS_VALIDACAO[["ressalvas"]]
    } else {
      .VIGIAR_STATUS_VALIDACAO[["nao_avaliado"]]
    }
  } else if (tem_status(.VIGIAR_STATUS_VALIDACAO[["ressalvas"]])) {
    .VIGIAR_STATUS_VALIDACAO[["ressalvas"]]
  } else {
    .VIGIAR_STATUS_VALIDACAO[["aprovado"]]
  }

  limitacoes <- c(
    paste(
      "A concordancia depende de referencia independente obtida no painel",
      "original; sem referencia o componente e marcado como nao avaliado."
    ),
    paste(
      "A repetibilidade da aquisicao online nao e testada localmente;",
      "o componente de reprodutibilidade cobre checksum e processamento."
    ),
    "Dados agregados por municipio/periodo nao permitem inferencia individual nem causal.",
    "O endpoint publico do Power BI nao e uma API contratual e pode mudar sem aviso.",
    "Concentracoes de PM2.5 do VIGIAR sao estimativas modeladas, nao medicoes diretas de estacoes de monitoramento."
  )

  checksum_dados <- vigiar_checksum(dados)
  res <- list(
    timestamp = Sys.time(),
    tabela = tabela,
    escopo = escopo,
    vigiar_version = as.character(utils::packageVersion("vigiar")),
    r_version = R.version.string,
    fonte = list(
      url = VIGIAR_BASE_URL,
      resource_key = VIGIAR_RESOURCE_KEY,
      model_id = VIGIAR_MODEL_ID,
      tabela = tabela
    ),
    checksum_dados = checksum_dados,
    n_rows = nrow(dados),
    n_cols = ncol(dados),
    status_geral = status_geral,
    componentes = componentes_df,
    problemas = problemas,
    limitacoes = limitacoes,
    auditoria = audit,
    concordancia = concordancia,
    reprodutibilidade = reprodutibilidade,
    estabilidade = estabilidade
  )
  class(res) <- "vigiar_validacao"

  if (!is.null(saida_dir)) {
    dir.create(saida_dir, showWarnings = FALSE, recursive = TRUE)
    utils::write.csv(
      componentes_df,
      file.path(saida_dir, "validacao_componentes.csv"),
      row.names = FALSE
    )
    utils::write.csv(
      problemas,
      file.path(saida_dir, "validacao_problemas.csv"),
      row.names = FALSE
    )
    if (!is.null(concordancia)) {
      utils::write.csv(
        concordancia$comparacao,
        file.path(saida_dir, "validacao_concordancia.csv"),
        row.names = FALSE
      )
    }
    writeLines(
      jsonlite::toJSON(
        list(
          timestamp = format(res$timestamp),
          vigiar_version = res$vigiar_version,
          tabela = res$tabela,
          checksum_dados = res$checksum_dados,
          status_geral = res$status_geral,
          componentes = componentes_df
        ),
        auto_unbox = TRUE, pretty = TRUE, dataframe = "rows"
      ),
      file.path(saida_dir, "validacao_resumo.json")
    )
  }

  if (!is.null(saida_html)) {
    dir.create(dirname(saida_html), showWarnings = FALSE, recursive = TRUE)
    html <- c(
      "<!DOCTYPE html><html lang=\"pt-BR\"><head><meta charset=\"utf-8\">",
      "<title>Relatorio de validacao vigiar</title>",
      "<style>body{font-family:Arial,sans-serif;margin:2rem;max-width:1100px}",
      "table{border-collapse:collapse;width:100%;margin:1rem 0}",
      "th,td{border:1px solid #ccc;padding:6px;text-align:left;font-size:0.9rem}",
      "th{background:#f0f4f8}code{background:#f5f5f5;padding:1px 4px}</style>",
      "</head><body>",
      "<h1>Relatorio consolidado de validacao - vigiar</h1>",
      sprintf("<p><strong>Data:</strong> %s</p>", format(res$timestamp)),
      sprintf("<p><strong>Versao do pacote:</strong> %s</p>", res$vigiar_version),
      sprintf(
        "<p><strong>Tabela:</strong> %s | <strong>Escopo:</strong> %s</p>",
        res$tabela, res$escopo
      ),
      sprintf(
        "<p><strong>Checksum dos dados:</strong> <code>%s</code></p>",
        res$checksum_dados
      ),
      sprintf("<h2>Status geral: %s</h2>", res$status_geral),
      "<h2>Componentes</h2>",
      .vigiar_html_tabela(componentes_df),
      "<h2>Problemas e ressalvas</h2>",
      .vigiar_html_tabela(problemas),
      "<h2>Limitacoes da avaliacao</h2>",
      paste0("<ul>", paste0(
        "<li>", .vigiar_html_escape(limitacoes), "</li>", collapse = ""
      ), "</ul>")
    )
    if (!is.null(concordancia)) {
      html <- c(
        html,
        "<h2>Concordancia com o painel</h2>",
        sprintf(
          "<p>Status: <strong>%s</strong> | comparaveis: %d | %s</p>",
          concordancia$status, concordancia$n_comparaveis,
          .vigiar_html_escape(paste(utils::capture.output(print(concordancia)), collapse = " "))
        )
      )
    }
    html <- c(html, "</body></html>")
    writeLines(html, saida_html, useBytes = TRUE)
  }

  res
}

#' Print method for consolidated validation report
#'
#' @param x A \code{vigiar_validacao} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' print(vigiar_validacao_completa(pm25_rj_sample))
#' @export
print.vigiar_validacao <- function(x, ...) {
  cat("# Validacao consolidada vigiar\n")
  cat(sprintf("Tabela: %s | escopo: %s\n", x$tabela, x$escopo))
  cat(sprintf("Status geral: %s\n", x$status_geral))
  cat(sprintf("Checksum: %s\n\n", substr(x$checksum_dados, 1, 32)))
  for (i in seq_len(nrow(x$componentes))) {
    c <- x$componentes[i, ]
    cat(sprintf("  [%s] %s: %s\n", c$status, c$componente, c$detalhes))
  }
  invisible(x)
}
