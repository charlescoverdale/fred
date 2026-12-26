# API key management for fred

# Package-level environment to store the API key
fred_env <- new.env(parent = emptyenv())

#' Set the FRED API key
#'
#' Sets the API key used to authenticate requests to the FRED API. The key
#' lasts for the current R session only; it is not written to disk. To keep it
#' for later sessions, put `FRED_API_KEY=your_key_here` in your `.Renviron`
#' file instead (`file.edit("~/.Renviron")` opens it) and restart R.
#'
#' Register for a free API key at
#' \url{https://fredaccount.stlouisfed.org/apikeys}.
#'
#' @param key Character. A 32-character FRED API key.
#'
#' @return Invisible `NULL`.
#'
#' @family configuration
#' @export
#' @examples
#' \dontrun{
#' fred_set_key("your_api_key_here")
#' }
fred_set_key <- function(key) {
  if (!is.character(key) || length(key) != 1L || is.na(key) ||
      !nzchar(trimws(key))) {
    cli::cli_abort("{.arg key} must be a non-empty character string.")
  }
  fred_env$api_key <- trimws(key)
  invisible(NULL)
}

#' Get the current FRED API key
#'
#' Returns the API key set via [fred_set_key()] or the `FRED_API_KEY`
#' environment variable, in that order. Raises an error if no key is found.
#' Typed on its own, it shows the key: take care where the output goes.
#'
#' @return Character. The API key.
#'
#' @family configuration
#' @export
#' @examples
#' # Is there a key?
#' has_key <- !inherits(try(fred_get_key(), silent = TRUE), "try-error")
#' has_key
fred_get_key <- function() {
  key <- fred_env$api_key %||% trimws(Sys.getenv("FRED_API_KEY", unset = ""))
  if (nchar(key) == 0L) {
    cli::cli_abort(c(
      "No FRED API key found.",
      "i" = "Set one with {.fn fred_set_key} or the {.envvar FRED_API_KEY} environment variable.",
      "i" = "Register for a free key at {.url https://fredaccount.stlouisfed.org/apikeys}."
    ), class = c("fred_error_key", "fred_error"))
  }
  key
}
