# Package: vigiar
# Rio de Janeiro state - official municipality registry
#
# Source: IBGE 2022 + SES-RJ health regions
# 92 municípios, 9 macrorregioes de saúde

# ---- RJ Municipality Registry ------------------------------------------------

RJ_MUNICIPIOS <- data.frame(
  codigo_ibge = c(
    330010, 330015, 330020, 330022, 330023, 330025, 330030, 330040, 330045,
    330050, 330060, 330070, 330080, 330090, 330093, 330095, 330100, 330110,
    330115, 330120, 330130, 330140, 330150, 330160, 330170, 330180, 330185,
    330187, 330190, 330200, 330205, 330210, 330220, 330225, 330227, 330230,
    330240, 330245, 330250, 330260, 330270, 330280, 330285, 330290, 330300,
    330310, 330320, 330330, 330340, 330350, 330360, 330370, 330380, 330385,
    330390, 330395, 330400, 330410, 330411, 330412, 330414, 330415, 330420,
    330430, 330440, 330450, 330452, 330455, 330460, 330470, 330475, 330480,
    330490, 330500, 330510, 330513, 330515, 330520, 330530, 330540, 330550,
    330555, 330560, 330570, 330575, 330580, 330590, 330600, 330610, 330615,
    330620, 330630
  ),
  municipio = c(
    "Angra dos Reis", "Aperibe", "Araruama", "Areal", "Armacao dos Buzios",
    "Arraial do Cabo", "Barra do Pirai", "Barra Mansa", "Belford Roxo",
    "Bom Jardim", "Bom Jesus do Itabapoana", "Cabo Frio",
    "Cachoeiras de Macacu", "Cambuci", "Carapebus",
    "Comendador Levy Gasparian", "Campos dos Goytacazes", "Cantagalo",
    "Cardoso Moreira", "Carmo", "Casimiro de Abreu", "Conceicao de Macabu",
    "Cordeiro", "Duas Barras", "Duque de Caxias",
    "Engenheiro Paulo de Frontin", "Guapimirim", "Iguaba Grande", "Itaborai",
    "Itaguai", "Italva", "Itaocara", "Itaperuna", "Itatiaia", "Japeri",
    "Laje do Muriae", "Macae", "Macuco", "Mage", "Mangaratiba", "Marica",
    "Mendes", "Mesquita", "Miguel Pereira", "Miracema", "Natividade",
    "Nilopolis", "Niteroi", "Nova Friburgo", "Nova Iguacu", "Paracambi",
    "Paraiba do Sul", "Paraty", "Paty do Alferes", "Petropolis", "Pinheiral",
    "Pirai", "Porciuncula", "Porto Real", "Quatis", "Queimados", "Quissama",
    "Resende", "Rio Bonito", "Rio Claro", "Rio das Flores", "Rio das Ostras",
    "Rio de Janeiro", "Santa Maria Madalena", "Santo Antonio de Padua",
    "Sao Francisco de Itabapoana", "Sao Fidelis", "Sao Goncalo",
    "Sao Joao da Barra", "Sao Joao de Meriti", "Sao Jose de Uba",
    "Sao Jose do Vale do Rio Preto", "Sao Pedro da Aldeia",
    "Sao Sebastiao do Alto", "Sapucaia", "Saquarema", "Seropedica",
    "Silva Jardim", "Sumidouro", "Tangua", "Teresopolis", "Trajano de Moraes",
    "Tres Rios", "Valenca", "Varre-Sai", "Vassouras", "Volta Redonda"
  ),
  macrorregiao_saude = c(
    "Baia da Ilha Grande", "Noroeste", "Baixada Litoranea", "Centro-Sul",
    "Baixada Litoranea", "Baixada Litoranea", "Medio Paraiba",
    "Medio Paraiba", "Metropolitana I", "Serrana", "Noroeste",
    "Baixada Litoranea", "Metropolitana II", "Noroeste", "Norte",
    "Centro-Sul", "Norte", "Serrana", "Norte", "Serrana", "Baixada Litoranea",
    "Norte", "Serrana", "Serrana", "Metropolitana I", "Centro-Sul",
    "Metropolitana II", "Baixada Litoranea", "Metropolitana II",
    "Metropolitana I", "Noroeste", "Noroeste", "Noroeste", "Medio Paraiba",
    "Metropolitana I", "Noroeste", "Norte", "Serrana", "Metropolitana I",
    "Metropolitana I", "Metropolitana II", "Centro-Sul", "Metropolitana I",
    "Centro-Sul", "Noroeste", "Noroeste", "Metropolitana I",
    "Metropolitana II", "Serrana", "Metropolitana I", "Metropolitana I",
    "Centro-Sul", "Baia da Ilha Grande", "Centro-Sul", "Serrana",
    "Medio Paraiba", "Medio Paraiba", "Noroeste", "Medio Paraiba",
    "Medio Paraiba", "Metropolitana I", "Norte", "Medio Paraiba",
    "Metropolitana II", "Medio Paraiba", "Serrana", "Norte",
    "Metropolitana II", "Serrana", "Noroeste", "Norte", "Norte",
    "Metropolitana II", "Norte", "Metropolitana I", "Noroeste", "Serrana",
    "Baixada Litoranea", "Serrana", "Centro-Sul", "Baixada Litoranea",
    "Metropolitana I", "Baixada Litoranea", "Serrana", "Metropolitana II",
    "Serrana", "Serrana", "Centro-Sul", "Medio Paraiba", "Noroeste",
    "Centro-Sul", "Medio Paraiba"
  ),
  regiao_saude = c(
    "Baia da Ilha Grande", "Noroeste", "Baixada Litoranea", "Centro-Sul",
    "Baixada Litoranea", "Baixada Litoranea", "Medio Paraiba",
    "Medio Paraiba", "Metropolitana I", "Serrana", "Noroeste",
    "Baixada Litoranea", "Metropolitana II", "Noroeste", "Norte",
    "Centro-Sul", "Norte", "Serrana", "Norte", "Serrana", "Baixada Litoranea",
    "Norte", "Serrana", "Serrana", "Metropolitana I", "Centro-Sul",
    "Metropolitana II", "Baixada Litoranea", "Metropolitana II",
    "Metropolitana I", "Noroeste", "Noroeste", "Noroeste", "Medio Paraiba",
    "Metropolitana I", "Noroeste", "Norte", "Serrana", "Metropolitana I",
    "Metropolitana I", "Metropolitana II", "Centro-Sul", "Metropolitana I",
    "Centro-Sul", "Noroeste", "Noroeste", "Metropolitana I",
    "Metropolitana II", "Serrana", "Metropolitana I", "Metropolitana I",
    "Centro-Sul", "Baia da Ilha Grande", "Centro-Sul", "Serrana",
    "Medio Paraiba", "Medio Paraiba", "Noroeste", "Medio Paraiba",
    "Medio Paraiba", "Metropolitana I", "Norte", "Medio Paraiba",
    "Metropolitana II", "Medio Paraiba", "Serrana", "Norte",
    "Metropolitana II", "Serrana", "Noroeste", "Norte", "Norte",
    "Metropolitana II", "Norte", "Metropolitana I", "Noroeste", "Serrana",
    "Baixada Litoranea", "Serrana", "Centro-Sul", "Baixada Litoranea",
    "Metropolitana I", "Baixada Litoranea", "Serrana", "Metropolitana II",
    "Serrana", "Serrana", "Centro-Sul", "Medio Paraiba", "Noroeste",
    "Centro-Sul", "Medio Paraiba"
  ),
  stringsAsFactors = FALSE
)

RJ_CODIGOS_VALIDOS <- c(
  "RJ", "rj", "Rio de Janeiro", "RIO DE JANEIRO"
)

RJ_MUNI_RANGE <- range(RJ_MUNICIPIOS$codigo_ibge)

# ---- RJ-specific functions ---------------------------------------------------

#' List all 92 Rio de Janeiro municipalities
#'
#' @return A data.frame with columns: codigo_ibge, municipio,
#'   macrorregiao_saude, regiao_saude.
#' @examples
#' head(vigiar_rj_municipios())
#' nrow(vigiar_rj_municipios())
#' @export
vigiar_rj_municipios <- function() {
  RJ_MUNICIPIOS
}

#' List Rio de Janeiro health macro-regions
#'
#' @return Character vector of the 9 macro-regions.
#' @examples
#' vigiar_rj_macrorregioes()
#' @export
vigiar_rj_macrorregioes <- function() {
  sort(unique(RJ_MUNICIPIOS$macrorregiao_saude))
}

#' List Rio de Janeiro health regions
#'
#' @return Character vector of health regions.
#' @examples
#' vigiar_rj_regioes_saude()
#' @export
vigiar_rj_regioes_saude <- function() {
  sort(unique(RJ_MUNICIPIOS$regiao_saude))
}

#' Summarise Rio de Janeiro VIGIAR data
#'
#' @param dados A processed VIGIAR tibble.
#' @param agregacao One of "municipio", "macrorregiao", or "regiao_saude".
#' @return A tibble with summary statistics.
#' @examples
#' dados <- data.frame(
#'   cod_municipio = c(330455L, 330170L),
#'   pm25_media = c(12.3, 18.9)
#' )
#' vigiar_rj_resumo(dados, agregacao = "municipio")
#' @export
vigiar_rj_resumo <- function(dados, agregacao = c("municipio", "macrorregiao", "regiao_saude")) {
  agregacao <- match.arg(agregacao)

  # Ensure data has cod_municipio
  col_muni <- intersect(c("cod_municipio", "muni", "id_muni", "ID_MUNI", "codigo_ibge"), names(dados))[1]
  if (is.na(col_muni)) stop("Coluna de codigo de municipio nao encontrada.")

  # Filter to RJ only
  dados_rj <- dados[dados[[col_muni]] >= RJ_MUNI_RANGE[1] &
                      dados[[col_muni]] <= RJ_MUNI_RANGE[2], ]

  if (nrow(dados_rj) == 0) {
    warning("Nenhum municipio do RJ encontrado nos dados.")
    return(tibble::tibble())
  }

  # Merge with registry
  merged <- merge(dados_rj, RJ_MUNICIPIOS,
    by.x = col_muni, by.y = "codigo_ibge",
    all.x = TRUE
  )

  # Aggregate
  if (agregacao == "municipio") {
    grp <- "municipio"
  } else if (agregacao == "macrorregiao") {
    grp <- "macrorregiao_saude"
  } else {
    grp <- "regiao_saude"
  }

  # Find numerical columns to summarise
  num_cols <- names(merged)[vapply(merged, is.numeric, logical(1))]
  num_cols <- setdiff(num_cols, c("cod_municipio", "ano", "mes"))

  if (length(num_cols) == 0) {
    return(tibble::as_tibble(merged))
  }

  result <- merged |>
    dplyr::group_by(dplyr::across(dplyr::all_of(grp))) |>
    dplyr::summarise(
      n_municipios = dplyr::n_distinct(.data[[col_muni]]),
      dplyr::across(dplyr::all_of(num_cols),
        list(
          media = ~ mean(.x, na.rm = TRUE),
          dp = ~ sd(.x, na.rm = TRUE),
          n = ~ sum(!is.na(.x))
        ),
        .names = "{.col}_{.fn}"
      ),
      .groups = "drop"
    )

  tibble::as_tibble(result)
}

#' Aggregate Rio de Janeiro data by health region
#'
#' @param dados A processed VIGIAR tibble with cod_municipio.
#' @param agregacao "macrorregiao" or "regiao_saude".
#' @return A tibble with aggregated data.
#' @examples
#' dados <- data.frame(
#'   cod_municipio = c(330455L, 330170L),
#'   pm25_media = c(12.3, 18.9)
#' )
#' vigiar_rj_series(dados, agregacao = "macrorregiao")
#' @export
vigiar_rj_series <- function(dados, agregacao = c("macrorregiao", "regiao_saude")) {
  agregacao <- match.arg(agregacao)
  vigiar_rj_resumo(dados, agregacao = agregacao)
}

#' Validate that data contains only RJ municipalities
#'
#' Checks IBGE codes, flags non-RJ municipalities, and reports issues.
#'
#' @param dados A data frame with a municipality code column.
#' @param col_muni Name of the municipality code column (auto-detected).
#' @return Invisibly, a list with validation results.
#' @examples
#' dados <- data.frame(cod_municipio = c(330455L, 355030L))
#' vigiar_validar_rj(dados)
#' @export
vigiar_validar_rj <- function(dados, col_muni = NULL) {
  if (is.null(col_muni)) {
    col_muni <- intersect(
      c(
        "cod_municipio", "muni", "id_muni", "ID_MUNI", "codigo_ibge",
        "cod_ibge", "codigo_municipio"
      ),
      names(dados)
    )[1]
  }
  if (is.na(col_muni)) stop("Coluna de codigo de municipio nao encontrada.")

  codigos <- unique(dados[[col_muni]])
  codigos <- codigos[!is.na(codigos)]

  if (length(codigos) == 0) {
    message("Nenhum municipio encontrado nos dados.")
    return(invisible(list(n_total = 0, n_rj = 0, n_fora_rj = 0, valido = TRUE)))
  }

  rj_codes <- RJ_MUNICIPIOS$codigo_ibge

  in_rj <- codigos[codigos %in% rj_codes]
  fora_rj <- codigos[!codigos %in% rj_codes]

  result <- list(
    n_total = length(codigos),
    n_rj = length(in_rj),
    n_fora_rj = length(fora_rj),
    codigos_fora_rj = fora_rj,
    municipios_rj_faltantes = setdiff(rj_codes, codigos),
    valido = length(fora_rj) == 0
  )

  if (!result$valido) {
    warning(sprintf(
      "ATENCAO: %d codigos NAO pertencem ao RJ: %s",
      length(fora_rj), paste(fora_rj, collapse = ", ")
    ))
  }

  if (length(result$municipios_rj_faltantes) > 0) {
    message(sprintf(
      "%d municipios do RJ nao estao nos dados.",
      length(result$municipios_rj_faltantes)
    ))
  } else {
    message(sprintf(
      "OK: todos os %d municipios do RJ presentes. Nenhum codigo externo.",
      length(in_rj)
    ))
  }

  invisible(result)
}

#' Download Rio de Janeiro VIGIAR data (convenience)
#'
#' Shortcut that downloads a table and filters for RJ municipalities.
#'
#' @param tabela Table name.
#' @param strategy Download strategy: \code{"auto"} (default, chooses best),
#'   \code{"direct"} (single download), or \code{"year"} (ASC+DESC partition).
#' @param ... Additional arguments passed to vigiar_baixar().
#' @return A tibble with RJ-only data.
#' @examples
#' \dontrun{
#' dados <- vigiar_baixar_rj("df_muni")
#' }
#' @export
vigiar_baixar_rj <- function(tabela, strategy = c("auto", "direct", "year"), ...) {
  strategy <- match.arg(strategy)

  # When the table has a UF column, filter RJ on the server. This avoids the
  # API row-cap truncation that affects year-partitioned downloads and returns
  # all available years without transferring the whole country table.
  if (!is.na(.vigiar_coluna_uf(tabela))) {
    dados <- vigiar_baixar(tabela, filtro_uf = "RJ", ...)
    return(tibble::as_tibble(.vigiar_filtrar_rj(dados)))
  }

  # For small tables: direct download works fine
  tabelas_pequenas <- c(
    "df_muni", "df_mes", "df_ano", "pop",
    "tb_brasil", "tb_uf", "tb_fracao", "tb_quartis",
    "legenda", "medidas", "aux_uf"
  )

  if (strategy == "auto") {
    if (tabela %in% tabelas_pequenas) {
      strategy <- "direct"
    } else {
      strategy <- "year"
    }
  }

  if (strategy == "direct") {
    return(.vigiar_baixar_rj_direct(tabela, ...))
  }

  if (strategy == "year") {
    .vigiar_baixar_rj_year(tabela, ...)
  }
}

#' Direct download + RJ filter
#' @keywords internal
.vigiar_baixar_rj_direct <- function(tabela, ...) {
  dados <- vigiar_baixar(tabela, ...)
  dados <- .vigiar_filtrar_rj(dados)
  dados
}

#' Year-partitioned download for large tables
#' @keywords internal
.vigiar_baixar_rj_year <- function(tabela, ...) {
  # For year partitioning, only request essential columns to keep
  # DM0 format predictable (4 columns = standard R=3/R=6 format)
  colunas_essenciais <- switch(tabela,
    df_anual = c("muni", "UF", "ano", "Media_pm25"),
    df_mensal = c("muni", "UF", "ano", "mes", "pm25"),
    df_dias = c("ID_MUNI", "mes", "ano", "n_dias_oms"),
    df_dias_conama = c("ID_MUNI", "mes", "ano", "n_dias_conama"),
    NULL
  )

  # Query 1: ASC order (earliest years, all municipalities)
  message("Baixando primeiros anos (ASC)...")
  d1 <- vigiar_baixar(tabela,
    colunas = colunas_essenciais,
    ordenar_por = "ano", direcao = "asc", ...
  )
  d1 <- .vigiar_filtrar_rj(d1)

  # Query 2: DESC order (latest years, all municipalities)
  message("Baixando ultimos anos (DESC)...")
  d2 <- vigiar_baixar(tabela,
    colunas = colunas_essenciais,
    ordenar_por = "ano", direcao = "desc", ...
  )
  d2 <- .vigiar_filtrar_rj(d2)

  # Combine and deduplicate
  dados <- rbind(d1, d2)
  dados <- dados[!duplicated(dados), ]
  rownames(dados) <- NULL

  message(sprintf("Total RJ: %d linhas (%d + %d).", nrow(dados), nrow(d1), nrow(d2)))
  tibble::as_tibble(dados)
}

#' Filter data frame to RJ municipalities
#' @keywords internal
.vigiar_filtrar_rj <- function(dados) {
  col_muni <- intersect(
    c("cod_municipio", "muni", "id_muni", "ID_MUNI", "MUN_COD", "cod_mun"),
    names(dados)
  )[1]
  col_uf <- intersect(c("sigla_uf", "UF", "UF_SIGLA"), names(dados))[1]

  if (!is.na(col_muni)) {
    n_antes <- nrow(dados)
    dados <- dados[dados[[col_muni]] >= RJ_MUNI_RANGE[1] &
                     dados[[col_muni]] <= RJ_MUNI_RANGE[2], ]
    message(sprintf("  Filtro RJ: %d -> %d linhas.", n_antes, nrow(dados)))
  } else if (!is.na(col_uf)) {
    n_antes <- nrow(dados)
    dados <- dados[toupper(dados[[col_uf]]) == "RJ", ]
    message(sprintf("  Filtro RJ (UF): %d -> %d linhas.", n_antes, nrow(dados)))
  }

  if (nrow(dados) > 0 && !is.na(col_muni)) {
    vigiar_validar_rj(dados, col_muni)
  } else if (nrow(dados) > 0) {
    message(sprintf(
      "  OK: %d linha(s) do RJ mantidas (sem coluna de codigo para validar).",
      nrow(dados)
    ))
  } else {
    message("  Nenhum municipio do RJ nesta consulta.")
  }

  dados
}

# ---- Campos dos Goytacazes (initial focus) -----------------------------------

#' IBGE code of Campos dos Goytacazes
#'
#' Returns the 6-digit IBGE code used by the VIGIAR tables for the
#' municipality of Campos dos Goytacazes, Rio de Janeiro.
#'
#' @return An integer scalar (330100L).
#' @examples
#' vigiar_campos_codigo()
#' @export
vigiar_campos_codigo <- function() {
  330100L
}

# -- Internal: municipality column lookup --------------------------------------

.vigiar_coluna_uf <- function(tabela = NULL) {
  candidatos <- c("UF", "sigla_uf", "UF_SIGLA", "uf")
  tem_esquema <- !is.null(tabela) && !is.null(.vigiar_env$esquema) &&
    tabela %in% names(.vigiar_env$esquema)
  nomes <- if (tem_esquema) {
    names(.vigiar_env$esquema[[tabela]])
  } else {
    character(0)
  }
  hit <- intersect(candidatos, nomes)
  if (length(hit) == 0L) NA_character_ else hit[1L]
}

.vigiar_coluna_municipio <- function(tabela = NULL) {
  candidatos <- c(
    "cod_municipio", "muni", "ID_MUNI", "MUN_COD", "cod_mun",
    "codigo_ibge", "Code"
  )
  tem_esquema <- !is.null(tabela) && !is.null(.vigiar_env$esquema) &&
    tabela %in% names(.vigiar_env$esquema)
  nomes <- if (tem_esquema) {
    names(.vigiar_env$esquema[[tabela]])
  } else if (!is.null(tabela)) {
    character(0)
  } else {
    character(0)
  }
  hit <- intersect(candidatos, nomes)
  if (length(hit) == 0L) NA_character_ else hit[1L]
}

#' Filter data to a single municipality
#'
#' Keeps rows whose municipality code equals `codigo_municipio`. This filter
#' is applied after the table download; it does not change the acquisition
#' mechanism and does not silently alter the data.
#'
#' @param dados A data frame with a municipality code column.
#' @param codigo_municipio IBGE municipality code (6 digits).
#' @param nome Optional municipality label used in messages.
#' @return A tibble with rows for the requested municipality.
#' @examples
#' dados <- data.frame(muni = c(330100L, 330455L), ano = 2022L)
#' vigiar_filtrar_municipio(dados, 330100L, "Campos dos Goytacazes")
#' @export
vigiar_filtrar_municipio <- function(dados, codigo_municipio, nome = NULL) {
  if (!is.data.frame(dados)) {
    stop("'dados' deve ser um data.frame.")
  }
  checkmate::assert_integerish(codigo_municipio, lower = 110001, upper = 530010, len = 1)
  col_muni <- intersect(
    c(
      "cod_municipio", "muni", "id_muni", "ID_MUNI", "MUN_COD",
      "cod_mun", "codigo_ibge"
    ),
    names(dados)
  )[1]
  if (is.na(col_muni)) {
    stop("Coluna de codigo de municipio nao encontrada.")
  }
  n_antes <- nrow(dados)
  dados <- dados[as.integer(dados[[col_muni]]) == as.integer(codigo_municipio), , drop = FALSE]
  rotulo <- nome %||% as.character(codigo_municipio)
  message(sprintf(
    "Filtro %s (%s): %d -> %d linhas.",
    rotulo, col_muni, n_antes, nrow(dados)
  ))
  tibble::as_tibble(dados)
}

#' Download VIGIAR data for Campos dos Goytacazes
#'
#' Shortcut that downloads a table and filters it to the municipality of
#' Campos dos Goytacazes (IBGE code 330100). This is the initial focus of
#' the package. The filter is applied after the table download, and the
#' result keeps the same columns returned by the source.
#'
#' @param tabela Table name.
#' @param ... Additional arguments passed to \code{vigiar_baixar()}.
#' @return A tibble with Campos dos Goytacazes rows, obtained with a
#'   server-side filter by IBGE code (330100).
#' @examples
#' \dontrun{
#' dados <- vigiar_baixar_campos("df_anual")
#' }
#' @export
vigiar_baixar_campos <- function(tabela, ...) {
  dados <- vigiar_baixar(
    tabela,
    filtro_municipio = vigiar_campos_codigo(),
    ...
  )
  vigiar_filtrar_municipio(dados, vigiar_campos_codigo(), "Campos dos Goytacazes")
}
