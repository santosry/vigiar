# Package: vigiar
# Concordance assessment between data retrieved by the package and the
# original VIGIAR panel (reference data exported from Power BI).

.VIGIAR_CONCORDANCIA_ALIASES <- list(
  cod_municipio = c(
    "cod_municipio", "muni", "id_muni", "ID_MUNI",
    "cod_ibge", "codigo_ibge", "MUN_COD"
  ),
  ano = c("ano", "Ano", "ANO", "year"),
  mes = c("mes", "Mes", "MES", "month")
)

.VIGIAR_CONCORDANCIA_VALORES <- c(
  "pm25_media_anual", "pm25_media", "pm25", "Media_pm25",
  "pm25_media_periodo", "estimativa", "valor", "categoria",
  "pm25_categoria", "categoria_oms", "categoria_conama"
)

.vigiar_concordancia_ler <- function(x, nome) {
  if (is.character(x) && length(x) == 1L) {
    if (!file.exists(x)) {
      stop("Arquivo de ", nome, " nao encontrado: ", x)
    }
    x <- utils::read.csv(
      x,
      check.names = FALSE,
      stringsAsFactors = FALSE
    )
  }
  if (!is.data.frame(x)) {
    stop("'", nome, "' deve ser um data.frame ou o caminho de um CSV.")
  }
  if (nrow(x) == 0L) {
    stop("'", nome, "' esta vazio.")
  }
  x
}

.vigiar_concordancia_coluna <- function(dados, canonico) {
  aliases <- .VIGIAR_CONCORDANCIA_ALIASES[[canonico]] %||% canonico
  hit <- intersect(aliases, names(dados))
  if (length(hit) == 0L) {
    return(NA_character_)
  }
  hit[1L]
}

.vigiar_concordancia_chaves <- function(pacote, painel, chaves = NULL) {
  if (!is.null(chaves)) {
    faltam <- setdiff(chaves, intersect(names(pacote), names(painel)))
    if (length(faltam) > 0L) {
      stop(
        "Coluna(s)-chave ausente(s) em um dos conjuntos: ",
        paste(faltam, collapse = ", ")
      )
    }
    return(as.character(chaves))
  }

  encontradas <- character(0)
  for (canonico in names(.VIGIAR_CONCORDANCIA_ALIASES)) {
    no_pacote <- .vigiar_concordancia_coluna(pacote, canonico)
    no_painel <- .vigiar_concordancia_coluna(painel, canonico)
    if (!is.na(no_pacote) && !is.na(no_painel)) {
      encontradas <- c(encontradas, canonico)
    }
  }

  if (length(encontradas) == 0L) {
    stop(
      "Nao foi possivel identificar colunas-chave em comum ",
      "(ex.: cod_municipio, ano). Informe 'chaves' manualmente."
    )
  }
  encontradas
}

.vigiar_concordancia_valor <- function(dados, colunas_chave, col = NULL, nome) {
  if (!is.null(col)) {
    if (!col %in% names(dados)) {
      stop("Coluna de valor '", col, "' nao encontrada em ", nome, ".")
    }
    return(col)
  }

  candidatas <- intersect(.VIGIAR_CONCORDANCIA_VALORES, names(dados))
  candidatas <- setdiff(candidatas, colunas_chave)
  if (length(candidatas) > 0L) {
    return(candidatas[1L])
  }

  numericas <- names(dados)[vapply(dados, is.numeric, logical(1))]
  numericas <- setdiff(numericas, colunas_chave)
  if (length(numericas) > 0L) {
    return(numericas[1L])
  }

  restantes <- setdiff(names(dados), colunas_chave)
  if (length(restantes) > 0L) {
    return(restantes[1L])
  }

  stop(
    "Nao foi possivel identificar a coluna de valor em ", nome,
    ". Informe 'col_valor_pacote'/'col_valor_painel'."
  )
}

.vigiar_concordancia_chave_str <- function(dados, colunas) {
  blocos <- lapply(colunas, function(col) {
    as.character(dados[[col]])
  })
  key_df <- as.data.frame(blocos, stringsAsFactors = FALSE)
  names(key_df) <- colunas
  list(
    key_df = key_df,
    chave = do.call(paste, c(key_df, sep = "\r"))
  )
}

.vigiar_concordancia_kappa <- function(x, y) {
  if (length(x) == 0L) {
    return(NA_real_)
  }
  if (length(x) != length(y)) {
    return(NA_real_)
  }
  niveis <- sort(unique(c(as.character(x), as.character(y))))
  niveis <- niveis[!is.na(niveis)]
  if (length(niveis) == 0L) {
    return(NA_real_)
  }
  tab <- table(
    factor(as.character(x), levels = niveis),
    factor(as.character(y), levels = niveis)
  )
  n <- sum(tab)
  if (n == 0L) {
    return(NA_real_)
  }
  po <- sum(diag(tab)) / n
  pe <- sum(rowSums(tab) * colSums(tab)) / n^2
  if (is.na(pe) || pe >= 1) {
    return(NA_real_)
  }
  (po - pe) / (1 - pe)
}

.vigiar_wilson_ci <- function(k, n, conf_level = 0.95) {
  if (is.na(n) || n <= 0) {
    return(c(NA_real_, NA_real_))
  }
  z <- stats::qnorm(1 - (1 - conf_level) / 2)
  p <- k / n
  den <- 1 + z^2 / n
  centro <- (p + z^2 / (2 * n)) / den
  meio <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / den
  c(max(0, centro - meio), min(1, centro + meio))
}

.vigiar_concordancia_bootstrap <- function(x, y, tipo = "numerico",
                                           tolerancia = 0.01,
                                           limiares = NULL,
                                           n_bootstrap = 1000L,
                                           conf_level = 0.95,
                                           seed = NULL) {
  n <- length(x)
  if (n_bootstrap <= 0L || n < 2L) {
    return(NULL)
  }

  if (!is.null(seed)) {
    if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
      old_seed <- get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
      on.exit(
        assign(".Random.seed", old_seed, envir = .GlobalEnv), # nolint
        add = TRUE
      )
    } else {
      on.exit(
        if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
          rm(".Random.seed", envir = .GlobalEnv)
        },
        add = TRUE
      )
    }
    set.seed(seed)
  }

  probs <- c((1 - conf_level) / 2, 1 - (1 - conf_level) / 2)
  quant <- function(v) {
    v <- v[!is.na(v)]
    if (length(v) == 0L) {
      return(c(NA_real_, NA_real_))
    }
    as.numeric(stats::quantile(v, probs = probs, names = FALSE, type = 7))
  }

  if (tipo == "numerico") {
    metricas <- c("vies", "mae", "rmse", "ccc", "concordancia_pct")
    mat <- matrix(NA_real_, nrow = n_bootstrap, ncol = length(metricas))
    colnames(mat) <- metricas
    lim_mat <- if (!is.null(limiares)) {
      matrix(
        NA_real_, nrow = n_bootstrap,
        ncol = 2L * length(limiares)
      )
    } else {
      NULL
    }

    for (b in seq_len(n_bootstrap)) {
      idx <- sample.int(n, n, replace = TRUE)
      xb <- x[idx]
      yb <- y[idx]
      d <- xb - yb
      mx <- mean(xb)
      my <- mean(yb)
      vx <- mean((xb - mx)^2)
      vy <- mean((yb - my)^2)
      cxy <- mean((xb - mx) * (yb - my))
      den <- vx + vy + (mx - my)^2
      mat[b, ] <- c(
        mean(d),
        mean(abs(d)),
        sqrt(mean(d^2)),
        if (den > 0) 2 * cxy / den else NA_real_,
        100 * mean(abs(d) <= tolerancia)
      )
      if (!is.null(limiares)) {
        for (j in seq_along(limiares)) {
          l <- limiares[j]
          a <- xb > l
          bb <- yb > l
          lim_mat[b, j] <- 100 * mean(a == bb)
          lim_mat[b, length(limiares) + j] <-
            .vigiar_concordancia_kappa(a, bb)
        }
      }
    }

    est <- .vigiar_concordancia_metricas_numericas(x, y, tolerancia)
    estimativas <- c(
      est$vies, est$mae, est$rmse, est$ccc, est$concordancia_pct
    )
    metricas_df <- do.call(
      rbind,
      lapply(seq_along(metricas), function(i) {
        ci <- quant(mat[, i])
        tibble::tibble(
          metrica = metricas[i],
          estimativa = estimativas[i],
          ic95_inferior = ci[1],
          ic95_superior = ci[2],
          n_reamostragens = as.integer(n_bootstrap),
          n_validos = as.integer(sum(!is.na(mat[, i])))
        )
      })
    )

    limiares_df <- NULL
    if (!is.null(limiares)) {
      limiares_df <- do.call(
        rbind,
        lapply(seq_along(limiares), function(j) {
          ci_acordo <- quant(lim_mat[, j])
          ci_kappa <- quant(lim_mat[, length(limiares) + j])
          tibble::tibble(
            limiar = as.numeric(limiares[j]),
            acordo_ic95_inferior = ci_acordo[1],
            acordo_ic95_superior = ci_acordo[2],
            kappa_ic95_inferior = ci_kappa[1],
            kappa_ic95_superior = ci_kappa[2]
          )
        })
      )
    }

    return(list(metricas = metricas_df, limiares = limiares_df))
  }

  xc <- as.character(x)
  yc <- as.character(y)
  mat <- matrix(NA_real_, nrow = n_bootstrap, ncol = 2L)
  colnames(mat) <- c("concordancia_exata_pct", "kappa")
  for (b in seq_len(n_bootstrap)) {
    idx <- sample.int(n, n, replace = TRUE)
    xb <- xc[idx]
    yb <- yc[idx]
    ok <- !is.na(xb) & !is.na(yb)
    mat[b, ] <- c(
      100 * mean(xb[ok] == yb[ok]),
      .vigiar_concordancia_kappa(xb[ok], yb[ok])
    )
  }
  est <- .vigiar_concordancia_metricas_cat(x, y)
  estimativas <- c(est$concordancia_exata_pct, est$kappa)
  metricas_df <- do.call(
    rbind,
    lapply(seq_along(colnames(mat)), function(i) {
      ci <- quant(mat[, i])
      tibble::tibble(
        metrica = colnames(mat)[i],
        estimativa = estimativas[i],
        ic95_inferior = ci[1],
        ic95_superior = ci[2],
        n_reamostragens = as.integer(n_bootstrap),
        n_validos = as.integer(sum(!is.na(mat[, i])))
      )
    })
  )
  list(metricas = metricas_df, limiares = NULL)
}

.vigiar_concordancia_metricas_numericas <- function(pacote, painel, tolerancia) {
  n <- length(pacote)
  empty <- list(
    tipo = "numerico",
    n_comparaveis = 0L,
    n_exatos = 0L,
    n_dentro_tolerancia = 0L,
    concordancia_exata_pct = NA_real_,
    concordancia_pct = NA_real_,
    vies = NA_real_,
    mae = NA_real_,
    rmse = NA_real_,
    erro_max_abs = NA_real_,
    erro_mediano_abs = NA_real_,
    erro_relativo_medio_pct = NA_real_,
    erro_relativo_mediano_pct = NA_real_,
    n_erro_relativo_na = 0L,
    correlacao_pearson = NA_real_,
    correlacao_spearman = NA_real_,
    ccc = NA_real_,
    kappa = NA_real_,
    ic95_bland_altman = c(inferior = NA_real_, superior = NA_real_)
  )
  if (n == 0L) {
    return(empty)
  }

  erro <- pacote - painel
  vies <- mean(erro)
  desvio_erro <- if (n >= 2L) stats::sd(erro) else NA_real_
  erro_abs <- abs(erro)

  exatos <- erro_abs == 0
  dentro <- erro_abs <= tolerancia

  relativo_aplicavel <- !is.na(painel) & painel != 0
  relativo <- 100 * erro_abs[relativo_aplicavel] / abs(painel[relativo_aplicavel])

  pearson <- NA_real_
  spearman <- NA_real_
  if (n >= 3L && stats::sd(pacote) > 0 && stats::sd(painel) > 0) {
    pearson <- stats::cor(pacote, painel, method = "pearson")
    spearman <- stats::cor(pacote, painel, method = "spearman")
  }

  ccc <- NA_real_
  if (n >= 2L) {
    media_x <- mean(pacote)
    media_y <- mean(painel)
    var_x <- mean((pacote - media_x)^2)
    var_y <- mean((painel - media_y)^2)
    cov_xy <- mean((pacote - media_x) * (painel - media_y))
    denominador <- var_x + var_y + (media_x - media_y)^2
    if (denominador > 0) {
      ccc <- 2 * cov_xy / denominador
    }
  }

  list(
    tipo = "numerico",
    n_comparaveis = n,
    n_exatos = sum(exatos),
    n_dentro_tolerancia = sum(dentro),
    concordancia_exata_pct = 100 * mean(exatos),
    concordancia_pct = 100 * mean(dentro),
    vies = vies,
    mae = mean(erro_abs),
    rmse = sqrt(mean(erro^2)),
    erro_max_abs = max(erro_abs),
    erro_mediano_abs = stats::median(erro_abs),
    erro_relativo_medio_pct = if (length(relativo) > 0) mean(relativo) else NA_real_,
    erro_relativo_mediano_pct = if (length(relativo) > 0) {
      stats::median(relativo)
    } else {
      NA_real_
    },
    n_erro_relativo_na = sum(!relativo_aplicavel),
    correlacao_pearson = pearson,
    correlacao_spearman = spearman,
    ccc = ccc,
    kappa = NA_real_,
    ic95_bland_altman = c(
      inferior = vies - 1.96 * desvio_erro,
      superior = vies + 1.96 * desvio_erro
    )
  )
}

.vigiar_concordancia_metricas_cat <- function(pacote, painel) {
  n <- length(pacote)
  if (n == 0L) {
    return(list(
      tipo = "categorico",
      n_comparaveis = 0L,
      n_exatos = 0L,
      n_dentro_tolerancia = 0L,
      concordancia_exata_pct = NA_real_,
      concordancia_pct = NA_real_,
      vies = NA_real_,
      mae = NA_real_,
      rmse = NA_real_,
      erro_max_abs = NA_real_,
      erro_mediano_abs = NA_real_,
      erro_relativo_medio_pct = NA_real_,
      erro_relativo_mediano_pct = NA_real_,
      n_erro_relativo_na = NA_integer_,
      correlacao_pearson = NA_real_,
      correlacao_spearman = NA_real_,
      ccc = NA_real_,
      kappa = NA_real_,
      ic95_bland_altman = c(inferior = NA_real_, superior = NA_real_)
    ))
  }

  x <- as.character(pacote)
  y <- as.character(painel)
  iguais <- !is.na(x) & !is.na(y) & x == y
  n_ok <- length(iguais)
  pct <- 100 * mean(iguais)
  kappa <- .vigiar_concordancia_kappa(x[!is.na(x) & !is.na(y)], y[!is.na(x) & !is.na(y)])

  list(
    tipo = "categorico",
    n_comparaveis = n_ok,
    n_exatos = sum(iguais),
    n_dentro_tolerancia = sum(iguais),
    concordancia_exata_pct = pct,
    concordancia_pct = pct,
    vies = NA_real_,
    mae = NA_real_,
    rmse = NA_real_,
    erro_max_abs = NA_real_,
    erro_mediano_abs = NA_real_,
    erro_relativo_medio_pct = NA_real_,
    erro_relativo_mediano_pct = NA_real_,
    n_erro_relativo_na = NA_integer_,
    correlacao_pearson = NA_real_,
    correlacao_spearman = NA_real_,
    ccc = NA_real_,
    kappa = kappa,
    ic95_bland_altman = c(inferior = NA_real_, superior = NA_real_)
  )
}

#' Assess concordance between package data and the original VIGIAR panel
#'
#' Compares a data frame obtained with **vigiar** (or processed by the
#' package) against a reference data frame exported from the original
#' VIGIAR panel. Rows are matched by key columns (municipality, year and,
#' optionally, month). Agreement is summarised with exact agreement,
#' absolute and relative differences, MAE, RMSE, correlation (descriptive
#' only, not a substitute for agreement), Lin's concordance correlation
#' coefficient (CCC), Bland-Altman limits and the percentage of pairs within
#' a pre-specified tolerance. For categorical indicators, exact agreement
#' and Cohen's kappa are reported instead.
#'
#' Correlation coefficients are never used as the decision rule for
#' concordance: the status is based on the proportion of pairs within the
#' pre-specified tolerance and on the magnitude of the differences.
#'
#' @param pacote Data frame retrieved/processed with **vigiar**, or path to
#'   a CSV file.
#' @param painel Reference data frame exported from the original VIGIAR
#'   panel, or path to a CSV file.
#' @param chaves Character vector of key columns present in both data
#'   frames. If \code{NULL}, common keys are auto-detected among
#'   municipality code (\code{cod_municipio}, \code{muni}, ...), year
#'   (\code{ano}) and month (\code{mes}).
#' @param col_valor_pacote Name of the value column in \code{pacote}.
#'   Auto-detected when \code{NULL}.
#' @param col_valor_painel Name of the value column in \code{painel}.
#'   Auto-detected when \code{NULL}.
#' @param tolerancia Absolute tolerance (in the unit of the variable, e.g.
#'   \eqn{\mu g/m^3}) defined a priori from the panel's display precision.
#'   Default: 0.01. Ignored for categorical indicators.
#' @param limiares Optional numeric vector of thresholds (e.g.
#'   \code{c(5, 15, 25)} for WHO/CONAMA reference levels) used to assess
#'   agreement of binary exceedance classification (percent agreement and
#'   Cohen's kappa).
#' @param tolerancias Optional numeric vector of alternative tolerances for
#'   sensitivity analysis. When supplied, a \code{sensibilidade} table is
#'   returned.
#' @param n_bootstrap Number of non-parametric bootstrap resamples of the
#'   paired observations used to estimate confidence intervals for the
#'   agreement metrics (bias, MAE, RMSE, CCC, percentage within tolerance and,
#'   when available, agreement and kappa by threshold). Default: 0 (disabled).
#' @param conf_level Confidence level for the bootstrap and Wilson intervals.
#'   Default: 0.95.
#' @param seed Optional integer seed for the bootstrap resampling. The global
#'   random-number state is restored on exit. Default: \code{NULL}.
#' @param tipo Indicator type: \code{"auto"} (default), \code{"numerico"}
#'   or \code{"categorico"}.
#' @return A \code{vigiar_concordancia} object with pairing counts, error
#'   metrics, optional classification agreement (with Wilson confidence
#'   intervals) and sensitivity analysis, optional bootstrap confidence
#'   intervals, the paired comparison table and the list of divergent pairs.
#' @examples
#' ref <- as.data.frame(pm25_rj_sample)
#' ref$pm25_media_anual <- ref$pm25_media_anual + 0.05
#' conc <- vigiar_concordancia(
#'   pm25_rj_sample, ref,
#'   chaves = c("cod_municipio", "ano"),
#'   n_bootstrap = 200,
#'   seed = 1
#' )
#' conc
#' @export
vigiar_concordancia <- function(pacote, painel,
                                chaves = NULL,
                                col_valor_pacote = NULL,
                                col_valor_painel = NULL,
                                tolerancia = 0.01,
                                limiares = NULL,
                                tolerancias = NULL,
                                n_bootstrap = 0L,
                                conf_level = 0.95,
                                seed = NULL,
                                tipo = c("auto", "numerico", "categorico")) {
  tipo <- match.arg(tipo)
  pacote <- .vigiar_concordancia_ler(pacote, "pacote")
  painel <- .vigiar_concordancia_ler(painel, "painel")
  checkmate::assert_number(tolerancia, lower = 0)
  if (!is.null(limiares)) {
    checkmate::assert_numeric(limiares, any.missing = FALSE)
  }
  if (!is.null(tolerancias)) {
    checkmate::assert_numeric(tolerancias, any.missing = FALSE, lower = 0)
  }
  checkmate::assert_count(n_bootstrap)
  checkmate::assert_number(conf_level, lower = 0, upper = 1)
  checkmate::assert_number(seed, lower = 0, null.ok = TRUE)

  chaves <- .vigiar_concordancia_chaves(pacote, painel, chaves)

  col_pacote_chave <- vapply(
    chaves,
    function(k) .vigiar_concordancia_coluna(pacote, k),
    character(1),
    USE.NAMES = FALSE
  )
  col_painel_chave <- vapply(
    chaves,
    function(k) .vigiar_concordancia_coluna(painel, k),
    character(1),
    USE.NAMES = FALSE
  )

  col_valor_pacote <- .vigiar_concordancia_valor(
    pacote, col_pacote_chave, col_valor_pacote, "pacote"
  )
  col_valor_painel <- .vigiar_concordancia_valor(
    painel, col_painel_chave, col_valor_painel, "painel"
  )

  if (tipo == "auto") {
    numerico_pacote <- is.numeric(pacote[[col_valor_pacote]])
    numerico_painel <- is.numeric(painel[[col_valor_painel]])
    tipo <- if (numerico_pacote && numerico_painel) "numerico" else "categorico"
  }

  kp <- .vigiar_concordancia_chave_str(pacote, col_pacote_chave)
  kq <- .vigiar_concordancia_chave_str(painel, col_painel_chave)

  chaves_ok_p <- stats::complete.cases(kp$key_df)
  chaves_ok_q <- stats::complete.cases(kq$key_df)

  chaves_p <- kp$chave[chaves_ok_p]
  chaves_q <- kq$chave[chaves_ok_q]

  if (anyDuplicated(chaves_p) > 0L) {
    stop(
      "Chaves duplicadas em 'pacote' (",
      sum(duplicated(chaves_p)),
      " registro(s)). Inclua mais colunas em 'chaves' (ex.: mes)."
    )
  }
  if (anyDuplicated(chaves_q) > 0L) {
    stop(
      "Chaves duplicadas em 'painel' (",
      sum(duplicated(chaves_q)),
      " registro(s)). Inclua mais colunas em 'chaves' (ex.: mes)."
    )
  }

  valor_pacote_ok <- if (tipo == "numerico") {
    as.numeric(pacote[[col_valor_pacote]][chaves_ok_p])
  } else {
    as.character(pacote[[col_valor_pacote]][chaves_ok_p])
  }
  valor_painel_ok <- if (tipo == "numerico") {
    as.numeric(painel[[col_valor_painel]][chaves_ok_q])
  } else {
    as.character(painel[[col_valor_painel]][chaves_ok_q])
  }

  df_p <- data.frame(
    .chave = chaves_p,
    .presente_pacote = TRUE,
    .valor_pacote = valor_pacote_ok,
    stringsAsFactors = FALSE
  )
  df_q <- data.frame(
    .chave = chaves_q,
    .presente_painel = TRUE,
    .valor_painel = valor_painel_ok,
    stringsAsFactors = FALSE
  )

  merged <- merge(df_p, df_q, by = ".chave", all = TRUE, sort = FALSE)
  merged$.presente_pacote[is.na(merged$.presente_pacote)] <- FALSE
  merged$.presente_painel[is.na(merged$.presente_painel)] <- FALSE

  ambos <- merged$.presente_pacote & merged$.presente_painel
  comparaveis <- ambos &
    !is.na(merged$.valor_pacote) & !is.na(merged$.valor_painel)

  metricas <- if (tipo == "numerico") {
    .vigiar_concordancia_metricas_numericas(
      merged$.valor_pacote[comparaveis],
      merged$.valor_painel[comparaveis],
      tolerancia
    )
  } else {
    .vigiar_concordancia_metricas_cat(
      merged$.valor_pacote[comparaveis],
      merged$.valor_painel[comparaveis]
    )
  }

  # Key columns attached to the merged rows (for discrepancy reporting)
  key_map_p <- data.frame(
    .chave = kp$chave[chaves_ok_p],
    kp$key_df[chaves_ok_p, , drop = FALSE],
    stringsAsFactors = FALSE
  )
  names(key_map_p) <- c(".chave", chaves)
  key_map_q <- data.frame(
    .chave = kq$chave[chaves_ok_q],
    kq$key_df[chaves_ok_q, , drop = FALSE],
    stringsAsFactors = FALSE
  )
  names(key_map_q) <- c(".chave", chaves)
  key_map <- rbind(key_map_p, key_map_q)
  key_map <- key_map[!duplicated(key_map$.chave), , drop = FALSE]

  comparacao <- data.frame(
    .chave = merged$.chave[comparaveis],
    valor_pacote = merged$.valor_pacote[comparaveis],
    valor_painel = merged$.valor_painel[comparaveis],
    stringsAsFactors = FALSE
  )
  if (tipo == "numerico") {
    comparacao$erro <- comparacao$valor_pacote - comparacao$valor_painel
    comparacao$erro_abs <- abs(comparacao$erro)
    comparacao$divergente <- comparacao$erro_abs > tolerancia
  } else {
    comparacao$erro <- NA_real_
    comparacao$erro_abs <- NA_real_
    comparacao$divergente <- comparacao$valor_pacote != comparacao$valor_painel
  }
  comparacao$concordante <- !comparacao$divergente
  comparacao <- merge(comparacao, key_map, by = ".chave", all.x = TRUE, sort = FALSE)
  comparacao$.chave <- NULL
  comparacao <- tibble::as_tibble(comparacao)
  if (tipo == "numerico") {
    comparacao <- comparacao[order(-comparacao$erro_abs), , drop = FALSE]
  }

  divergencias <- tibble::as_tibble(
    comparacao[comparacao$divergente, , drop = FALSE]
  )

  x_comp <- if (tipo == "numerico") {
    as.numeric(merged$.valor_pacote[comparaveis])
  } else {
    NULL
  }
  y_comp <- if (tipo == "numerico") {
    as.numeric(merged$.valor_painel[comparaveis])
  } else {
    NULL
  }

  classificacao <- NULL
  if (!is.null(limiares) && metricas$n_comparaveis > 0L && tipo == "numerico") {
    x <- x_comp
    y <- y_comp
    n_acordo <- vapply(
      limiares, function(l) sum((x > l) == (y > l)), integer(1)
    )
    ci_acordo <- lapply(seq_along(limiares), function(j) {
      .vigiar_wilson_ci(n_acordo[j], length(x), conf_level)
    })
    classificacao <- tibble::tibble(
      limiar = as.numeric(limiares),
      n_acima_pacote = vapply(
        limiares, function(l) sum(x > l), integer(1)
      ),
      n_acima_painel = vapply(
        limiares, function(l) sum(y > l), integer(1)
      ),
      acordo_pct = vapply(limiares, function(l) {
        100 * mean((x > l) == (y > l))
      }, numeric(1)),
      acordo_ic95_inferior = vapply(ci_acordo, `[`, numeric(1), 1L) * 100,
      acordo_ic95_superior = vapply(ci_acordo, `[`, numeric(1), 2L) * 100,
      kappa = vapply(limiares, function(l) {
        .vigiar_concordancia_kappa(x > l, y > l)
      }, numeric(1))
    )
  }

  sensibilidade <- NULL
  if (!is.null(tolerancias) && tipo == "numerico" && metricas$n_comparaveis > 0L) {
    erro_abs <- abs(
      merged$.valor_pacote[comparaveis] - merged$.valor_painel[comparaveis]
    )
    sensibilidade <- tibble::tibble(
      tolerancia = as.numeric(tolerancias),
      n_dentro = vapply(tolerancias, function(t) sum(erro_abs <= t), integer(1)),
      concordancia_pct = vapply(tolerancias, function(t) {
        100 * mean(erro_abs <= t)
      }, numeric(1))
    )
  }

  bootstrap <- NULL
  if (n_bootstrap > 0L && metricas$n_comparaveis >= 2L) {
    bs <- .vigiar_concordancia_bootstrap(
      x = if (tipo == "numerico") x_comp else merged$.valor_pacote[comparaveis],
      y = if (tipo == "numerico") y_comp else merged$.valor_painel[comparaveis],
      tipo = tipo,
      tolerancia = tolerancia,
      limiares = if (tipo == "numerico") limiares else NULL,
      n_bootstrap = as.integer(n_bootstrap),
      conf_level = conf_level,
      seed = seed
    )
    if (!is.null(bs)) {
      bootstrap <- c(
        list(
          n_reamostragens = as.integer(n_bootstrap),
          nivel_confianca = conf_level,
          seed = seed,
          n_comparaveis = metricas$n_comparaveis
        ),
        bs
      )
      if (!is.null(classificacao) && !is.null(bs$limiares)) {
        classificacao$kappa_ic95_inferior <-
          bs$limiares$kappa_ic95_inferior
        classificacao$kappa_ic95_superior <-
          bs$limiares$kappa_ic95_superior
      }
    }
  }

  status <- if (metricas$n_comparaveis == 0L) {
    "sem_dados"
  } else if (tipo == "numerico" && metricas$erro_max_abs <= tolerancia) {
    "identico"
  } else if (tipo == "categorico" && all(!comparacao$divergente)) {
    "identico"
  } else if (metricas$concordancia_pct >= 95) {
    "concordante"
  } else {
    "divergente"
  }

  estrutura <- list(
    chaves = chaves,
    coluna_pacote = col_valor_pacote,
    coluna_painel = col_valor_painel,
    tipo = tipo,
    tolerancia = tolerancia,
    n_pacote = nrow(pacote),
    n_painel = nrow(painel),
    n_pareadas = sum(ambos),
    n_apenas_pacote = sum(merged$.presente_pacote & !merged$.presente_painel),
    n_apenas_painel = sum(!merged$.presente_pacote & merged$.presente_painel),
    n_chaves_incompletas_pacote = sum(!chaves_ok_p),
    n_chaves_incompletas_painel = sum(!chaves_ok_q),
    n_pareadas_na = sum(ambos) - sum(comparaveis),
    n_comparaveis = metricas$n_comparaveis,
    metricas = metricas,
    classificacao = classificacao,
    sensibilidade = sensibilidade,
    bootstrap = bootstrap,
    comparacao = comparacao,
    divergencias = divergencias,
    status = status,
    timestamp = Sys.time()
  )

  class(estrutura) <- "vigiar_concordancia"
  estrutura
}

#' Print a concordance assessment
#'
#' @param x A \code{vigiar_concordancia} object.
#' @param ... Additional arguments (ignored).
#' @return Invisibly, \code{x}.
#' @examples
#' ref <- as.data.frame(pm25_rj_sample)
#' conc <- vigiar_concordancia(
#'   pm25_rj_sample, ref,
#'   chaves = c("cod_municipio", "ano")
#' )
#' print(conc)
#' @export
print.vigiar_concordancia <- function(x, ...) {
  fmt <- function(v) {
    if (length(v) == 0L || is.na(v)) {
      "NA"
    } else {
      trimws(formatC(v, digits = 4, format = "fg"))
    }
  }

  cat("# Concordancia vigiar x painel VIGIAR\n")
  cat(sprintf(
    "Pares: %d pareados | %d apenas no pacote | %d apenas no painel\n",
    x$n_pareadas, x$n_apenas_pacote, x$n_apenas_painel
  ))
  if (x$n_chaves_incompletas_pacote > 0L || x$n_chaves_incompletas_painel > 0L) {
    cat(sprintf(
      "Chaves incompletas (ignoradas): %d no pacote | %d no painel\n",
      x$n_chaves_incompletas_pacote, x$n_chaves_incompletas_painel
    ))
  }
  cat(sprintf(
    "Comparaveis: %d | pares com ausente: %d | tipo: %s\n",
    x$n_comparaveis, x$n_pareadas_na, x$tipo
  ))
  cat(sprintf(
    "Coluna de valor: %s (pacote) vs %s (painel)\n",
    x$coluna_pacote, x$coluna_painel
  ))

  m <- x$metricas
  cat("\n")
  if (x$tipo == "numerico") {
    cat(sprintf(
      "Vies medio: %s | MAE: %s | RMSE: %s\n",
      fmt(m$vies), fmt(m$mae), fmt(m$rmse)
    ))
    cat(sprintf(
      "Erro maximo absoluto: %s | erro mediano absoluto: %s\n",
      fmt(m$erro_max_abs), fmt(m$erro_mediano_abs)
    ))
    cat(sprintf(
      "Erro relativo medio: %s%% | mediano: %s%% (n nao aplicavel: %d)\n",
      fmt(m$erro_relativo_medio_pct), fmt(m$erro_relativo_mediano_pct),
      m$n_erro_relativo_na
    ))
    cat(sprintf(
      "Concordancia exata: %s%% | dentro da tolerancia (|erro| <= %s): %s%%\n",
      fmt(m$concordancia_exata_pct), fmt(x$tolerancia), fmt(m$concordancia_pct)
    ))
    cat(sprintf(
      "Correlacao (descritiva) Pearson: %s | Spearman: %s | CCC: %s\n",
      fmt(m$correlacao_pearson), fmt(m$correlacao_spearman), fmt(m$ccc)
    ))
    cat(sprintf(
      "Bland-Altman 95%%: [%s, %s]\n",
      fmt(m$ic95_bland_altman[["inferior"]]),
      fmt(m$ic95_bland_altman[["superior"]])
    ))
  } else {
    cat(sprintf(
      "Concordancia exata: %s%% | kappa: %s\n",
      fmt(m$concordancia_exata_pct), fmt(m$kappa)
    ))
  }
  cat(sprintf("Divergencias (> tolerancia): %d\n", nrow(x$divergencias)))

  if (!is.null(x$sensibilidade)) {
    cat("\nSensibilidade a tolerancia:\n")
    for (i in seq_len(nrow(x$sensibilidade))) {
      linha <- x$sensibilidade[i, ]
      cat(sprintf(
        "  tolerancia %s: %d/%d dentro (%s%%)\n",
        fmt(linha$tolerancia), linha$n_dentro, x$n_comparaveis,
        fmt(linha$concordancia_pct)
      ))
    }
  }

  if (!is.null(x$classificacao)) {
    cat("\nClassificacao por limiar:\n")
    for (i in seq_len(nrow(x$classificacao))) {
      linha <- x$classificacao[i, ]
      cat(sprintf(
        "  limiar %s: acordo %s%% (IC95 %s-%s) | kappa %s (acima: %d pacote vs %d painel)\n",
        fmt(linha$limiar), fmt(linha$acordo_pct),
        fmt(linha$acordo_ic95_inferior), fmt(linha$acordo_ic95_superior),
        fmt(linha$kappa),
        linha$n_acima_pacote, linha$n_acima_painel
      ))
    }
  }

  if (!is.null(x$bootstrap) && !is.null(x$bootstrap$metricas)) {
    cat(sprintf(
      "\nBootstrap (%d reamostragens, IC95%% percentil):\n",
      x$bootstrap$n_reamostragens
    ))
    bm <- x$bootstrap$metricas
    for (i in seq_len(nrow(bm))) {
      cat(sprintf(
        "  %s: %s (IC95 %s-%s)\n",
        bm$metrica[i], fmt(bm$estimativa[i]),
        fmt(bm$ic95_inferior[i]), fmt(bm$ic95_superior[i])
      ))
    }
  }

  cat(sprintf("\nStatus: %s\n", x$status))
  invisible(x)
}
