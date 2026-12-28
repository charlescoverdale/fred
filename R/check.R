# Checks of what the user gives. Each stops with a message that names the
# argument and says what is allowed.

#' Use the second value if the first is `NULL`
#' @noRd
`%||%` <- function(a, b) if (is.null(a)) b else a


#' Check series IDs and return them as FRED writes them
#'
#' FRED finds a series whatever the case of its ID, so `"gdp"` works. IDs are
#' returned in capitals, so that results, column names and saved files do not
#' depend on how the ID was typed.
#' @noRd
check_series_id <- function(series_id, single = FALSE, call = parent.frame()) {
  if (missing(series_id)) series_id <- NULL
  ok <- is.character(series_id) && length(series_id) > 0L && !anyNA(series_id) &&
    all(nzchar(trimws(series_id))) && !(single && length(series_id) != 1L)
  if (!ok) {
    cli::cli_abort(
      if (single) {
        "{.arg series_id} must be a single FRED series ID, such as {.val GDP}."
      } else {
        "{.arg series_id} must be one or more FRED series IDs, such as {.val GDP} or {.code c(\"GDP\", \"UNRATE\")}."
      },
      call = call
    )
  }
  unique(toupper(trimws(series_id)))
}


#' Check a single date and return it as "YYYY-MM-DD", or `NULL`
#' @noRd
check_date <- function(x, arg, call = parent.frame()) {
  if (is.null(x)) return(NULL)
  d <- if (length(x) != 1L || is.na(x)) {
    NA
  } else if (inherits(x, "Date")) {
    x
  } else if (inherits(x, "POSIXt")) {
    as.Date(format(x, "%Y-%m-%d"))
  } else if (is.character(x) && grepl("^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}$", trimws(x))) {
    as.Date(trimws(x), format = "%Y-%m-%d")
  } else {
    NA
  }
  if (is.na(d)) {
    cli::cli_abort(c(
      "{.arg {arg}} must be a single date.",
      "i" = "Give a {.cls Date} or a {.val YYYY-MM-DD} string that is a real day."
    ), call = call)
  }
  format(d, "%Y-%m-%d")
}


#' Check that `from` is not after `to`
#' @noRd
check_range <- function(from, to, call = parent.frame()) {
  if (!is.null(from) && !is.null(to) && as.Date(from) > as.Date(to)) {
    cli::cli_abort("{.arg from} ({from}) is after {.arg to} ({to}).", call = call)
  }
}


#' Read a vector as dates, or say that it cannot be read
#'
#' `as.Date()` reads "01/02/2020" as the year 1 and stops, or not, depending on
#' the first element.
#' @noRd
as_dates <- function(x, arg, call = parent.frame()) {
  if (inherits(x, "Date")) return(x)
  if (inherits(x, "POSIXt")) return(as.Date(format(x, "%Y-%m-%d")))
  if (is.factor(x)) x <- as.character(x)
  if (is.atomic(x) && all(is.na(x))) return(as.Date(rep(NA_character_, length(x))))
  if (is.character(x)) {
    ok <- is.na(x) | grepl("^[0-9]{4}-[0-9]{1,2}-[0-9]{1,2}", x)
    d <- as.Date(ifelse(ok, substr(x, 1L, 10L), NA_character_), format = "%Y-%m-%d")
    if (!any(is.na(d) & !is.na(x))) return(d)
  }
  cli::cli_abort(
    "{.arg {arg}} must hold dates: {.cls Date} values or {.val YYYY-MM-DD} strings.",
    call = call
  )
}


#' Check a choice from a list
#' @noRd
check_choice <- function(x, valid, arg, null = FALSE, call = parent.frame()) {
  if (null && is.null(x)) return(invisible())
  if (!is.character(x) || length(x) != 1L || is.na(x) || !x %in% valid) {
    cli::cli_abort(c("{.arg {arg}} must be one of {.val {valid}}.",
                     "i" = if (null) "Or {.code NULL} for the series' own frequency."),
                   call = call)
  }
}


#' Check `format`. The whole vector of choices, the default, means the first
#' @noRd
check_format <- function(format, valid, call = parent.frame()) {
  if (identical(format, valid)) return(valid[1L])
  check_choice(format, valid, "format", call = call)
  format
}


#' @noRd
check_flag <- function(x, arg, call = parent.frame()) {
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    cli::cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = call)
  }
}


#' Check for a single piece of text
#' @param example In cli's markup.
#' @noRd
check_text <- function(x, arg, example, call = parent.frame()) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(trimws(x))) {
    cli::cli_abort(paste0("{.arg {arg}} must be a single, non-empty character string, such as ",
                          example, "."), call = call)
  }
}


#' Check the arguments that every observation function shares
#' @noRd
check_obs_args <- function(units, aggregation, frequency, cache, call = parent.frame()) {
  check_choice(units, c("lin", "chg", "ch1", "pch", "pc1", "pca", "cch", "cca", "log"),
               "units", call = call)
  check_choice(aggregation, c("avg", "sum", "eop"), "aggregation", call = call)
  check_choice(frequency, c("d", "w", "bw", "m", "q", "sa", "a"), "frequency",
               null = TRUE, call = call)
  check_flag(cache, "cache", call = call)
}


#' The number of results asked for: a whole number of at least one, or `Inf`
#' @noRd
check_limit <- function(limit, call = parent.frame()) {
  if (!is.numeric(limit) || length(limit) != 1L || is.na(limit) || limit < 1 ||
      (is.finite(limit) && limit != round(limit))) {
    cli::cli_abort("{.arg limit} must be a single whole number of at least 1, or {.code Inf}.",
                   call = call)
  }
}


#' The number of a release
#' @noRd
check_release_id <- function(id, call = parent.frame()) {
  if (missing(id)) id <- NULL
  num <- if (is.character(id) && length(id) == 1L && grepl("^[0-9]+$", id)) {
    as.numeric(id)
  } else {
    id
  }
  if (!is.numeric(num) || length(num) != 1L || is.na(num) || num < 0 ||
      num != round(num) || num > .Machine$integer.max) {
    cli::cli_abort(c(
      "{.arg release_id} must be a single whole number, such as {.val {53L}} for GDP.",
      "i" = "{.code fred_request(\"series/release\", series_id = \"GDP\")} gives the release of a series."
    ), call = call)
  }
  as.integer(num)
}
