# Gera artefatos de release versionada (sem DOI; DOI depende de submissão).
# Uso: Rscript data-raw/release/gerar_release.R

`%||%` <- function(x, y) if (is.null(x)) y else x

if (!file.exists("DESCRIPTION")) stop("Execute da raiz do repositório.")
ver <- unname(read.dcf("DESCRIPTION", fields = "Version")[1, 1])
dir.create("dist", showWarnings = FALSE, recursive = TRUE)
dir.create("documentos/release", showWarnings = FALSE, recursive = TRUE)

# Consistência de versão
status <- system2(
  file.path(R.home("bin"), "Rscript"),
  args = ".github/version-check.R"
)
if (!identical(status, 0L)) stop("Versões inconsistentes entre artefatos.")

# Build do tarball a partir do diretório pai de dist/ (ignora dist via .Rbuildignore)
owd <- setwd("dist")
on.exit(setwd(owd), add = TRUE)
build <- system2(
  file.path(R.home("bin"), "R"),
  args = c("CMD", "build", "--no-build-vignettes", "--no-manual", ".."),
  stdout = TRUE, stderr = TRUE
)
writeLines(build, "build.log")
rc <- attr(build, "status") %||% 0L
if (!identical(as.integer(rc), 0L)) stop("Falha no R CMD build; ver dist/build.log")
tarball <- list.files(".", pattern = sprintf("^vigiar_%s\\.tar\\.gz$", ver),
                      full.names = TRUE)
if (length(tarball) != 1L) stop("Tarball não encontrado após build.")
sha <- paste(format(openssl::sha256(readBin(
  tarball, "raw", n = file.info(tarball)$size
))), collapse = "")
writeLines(sprintf("%s  %s", sha, basename(tarball)), "SHA256SUMS")

# Ambiente reprodutível
pkgs <- c("checkmate", "cli", "curl", "dplyr", "httr2", "jsonlite",
          "openssl", "rlang", "tibble", "tools", "testthat", "withr",
          "knitr", "rmarkdown", "lifecycle", "arrow")
vers <- vapply(pkgs, function(p) {
  if (requireNamespace(p, quietly = TRUE)) as.character(utils::packageVersion(p)) else NA_character_
}, character(1))
git_commit <- tryCatch(
  system2("git", c("rev-parse", "HEAD"), stdout = TRUE, stderr = FALSE)[1],
  error = function(e) NA_character_
)
ambiente <- list(
  data = format(Sys.Date(), "%Y-%m-%d"),
  vigiar_version = ver,
  r_version = R.version.string,
  platform = R.version$platform,
  git_commit = git_commit,
  tarball = basename(tarball),
  tarball_sha256 = sha,
  doi = "pendente de submissão do manuscrito",
  dependencias = as.list(vers)
)
writeLines(
  jsonlite::toJSON(ambiente, auto_unbox = TRUE, pretty = TRUE, na = "null"),
  file.path("..", "documentos", "release", "ambiente_reprodutivel.json")
)
cat("Release gerada:", file.path("dist", basename(tarball)), "\nSHA-256:", sha, "\n")
