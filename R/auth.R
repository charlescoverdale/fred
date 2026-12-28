# The API key

# Holds the key set in this session
fred_env <- new.env(parent = emptyenv())

#' Set the FRED API key
#'
#' FRED needs a free key. Get one at
#' <https://fredaccount.stlouisfed.org/apikeys>.
#'
#' `fred_set_key()` keeps the key for this R session only and writes nothing to
#' disk. To keep it for good, put this line in your `.Renviron` file
#' (`file.edit("~/.Renviron")` opens it) and restart R:
#'
#' ```
#' FRED_API_KEY=your_key_here
#' ```
#'
#' A key given to `fred_set_key()` is used before the one in `.Renviron`.
#' [fred_md()], [fred_qd()] and [fred_recession_dates()] need no key.
#'
#' @param key Your key: 32 letters and digits, as a character string.
#'
#' @return `NULL`, invisibly.
#'
#' @family settings
#' @export
#' @examples
#' \dontrun{
#' fred_set_key("your_key_here")
#' }
fred_set_key <- function(key) {
  if (missing(key)) key <- NULL
  if (!is.character(key) || length(key) != 1L || is.na(key) || !nzchar(trimws(key))) {
    cli::cli_abort(c(
      "{.arg key} must be a single, non-empty character string.",
      "i" = "Get a free key at {.url https://fredaccount.stlouisfed.org/apikeys}."
    ))
  }
  fred_env$api_key <- trimws(key)
  invisible(NULL)
}


#' The key for this session, or the one in `FRED_API_KEY`
#' @noRd
api_key <- function() {
  key <- fred_env$api_key %||% trimws(Sys.getenv("FRED_API_KEY", unset = ""))
  if (!nzchar(key)) {
    cli::cli_abort(c(
      "FRED needs an API key, and none is set.",
      "i" = "Get a free one at {.url https://fredaccount.stlouisfed.org/apikeys}.",
      "i" = "Then use {.code fred_set_key(\"your_key\")}, or put it in {.file ~/.Renviron} as {.envvar FRED_API_KEY}."
    ), class = c("fred_error_key", "fred_error"), call = NULL)
  }
  key
}
