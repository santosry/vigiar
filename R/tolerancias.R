# Package: vigiar
# Pre-specified absolute tolerances by indicator, based on the panel display
# precision. Stored as a CSV in inst/extdata for FAIR reuse.

#' Pre-specified tolerances by indicator
#'
#' Returns the tolerance table used to evaluate agreement between the
#' package and the original VIGIAR panel. Each tolerance is defined a priori
#' from the precision used to display the indicator in the panel.
#'
#' @return A tibble with columns `indicador`, `unidade`,
#'   `precisao_exibicao`, `tolerancia_absoluta` and `justificativa`.
#' @examples
#' vigiar_tolerancias_indicadores()
#' @export
vigiar_tolerancias_indicadores <- function() {
  path <- system.file(
    "extdata", "tolerancias_indicadores.csv",
    package = "vigiar", mustWork = TRUE
  )
  tbl <- utils::read.csv(
    path,
    stringsAsFactors = FALSE,
    encoding = "UTF-8"
  )
  tibble::as_tibble(tbl)
}

#' Absolute tolerance for one indicator
#'
#' @param indicador Indicator name, for example `"pm25_media_anual"`.
#' @return A numeric scalar (absolute tolerance in the indicator unit).
#' @examples
#' vigiar_tolerancia_indicador("pm25_media_anual")
#' @export
vigiar_tolerancia_indicador <- function(indicador) {
  checkmate::assert_string(indicador)
  tab <- vigiar_tolerancias_indicadores()
  row <- tab[tab$indicador == indicador, , drop = FALSE]
  if (nrow(row) == 0L) {
    stop(
      "Indicador '", indicador, "' sem tolerancia pre-especificada. ",
      "Consulte vigiar_tolerancias_indicadores()."
    )
  }
  as.numeric(row$tolerancia_absoluta[1])
}
