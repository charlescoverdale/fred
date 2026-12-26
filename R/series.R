# Series observation and metadata functions

#' Coalesce helper (avoids importing magrittr)
#' @noRd
`%||%` <- function(a, b) if (is.null(a)) b else a


#' Build a cache key for one observation request
#'
#' Backwards compatible with v0.1.x: when realtime/output_type/vintage_dates
#' are not set, the key matches the old format so existing caches keep
#' working after upgrade. A list of vintage dates goes in as its MD5 sum:
#' its length, first and last date are the same for many different lists.
#'
#' @noRd
fred_cache_key <- function(sid, units, aggregation, frequency, from, to,
                           realtime_start = NULL, realtime_end = NULL,
                           output_type = NULL, vintage_dates = NULL) {
  key <- paste0("obs_", utils::URLencode(sid, reserved = TRUE),
                "_", units, "_", aggregation,
                if (!is.null(frequency)) paste0("_", frequency),
                if (!is.null(from)) paste0("_from_", from),
                if (!is.null(to))   paste0("_to_", to))
  if (!is.null(realtime_start) || !is.null(realtime_end)) {
    key <- paste0(key, "_rt", realtime_start %||% "", "-", realtime_end %||% "")
  }
  if (!is.null(output_type)) {
    key <- paste0(key, "_ot", output_type)
  }
  if (!is.null(vintage_dates)) {
    vd <- unlist(strsplit(as.character(vintage_dates), ",", fixed = TRUE))
    key <- paste0(key, "_vd", length(vd), "-", .fred_md5(vd))
  }
  key
}


#' Check one or more series IDs and return them as FRED writes them
#'
#' FRED finds a series whatever the case of its ID, so `"gdp"` works. IDs are
#' returned in capitals, so that results, column names and cached files do not
#' depend on how the ID was typed.
#' @noRd
check_series_id <- function(series_id, single = FALSE, call = parent.frame()) {
  if (single && (!is.character(series_id) || length(series_id) != 1L)) {
    cli::cli_abort("{.arg series_id} must be a single character string.",
                   call = call)
  }
  if (!is.character(series_id) || length(series_id) == 0L || anyNA(series_id) ||
      !all(nzchar(trimws(series_id)))) {
    cli::cli_abort("{.arg series_id} must be a non-empty character vector.",
                   call = call)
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


#' Check the arguments that every observation function shares
#' @noRd
check_choice <- function(x, valid, arg, null = FALSE, call = parent.frame()) {
  if (null && is.null(x)) return(invisible())
  if (!is.character(x) || length(x) != 1L || is.na(x) || !x %in% valid) {
    cli::cli_abort(c("{.arg {arg}} must be one of {.val {valid}}.",
                     "i" = if (null) "Or {.code NULL} for the series' own frequency."),
                   call = call)
  }
}

fred_units <- c("lin", "chg", "ch1", "pch", "pc1", "pca", "cch", "cca", "log")

check_obs_args <- function(units, aggregation, frequency, call = parent.frame()) {
  check_choice(units, fred_units, "units", call = call)
  check_choice(aggregation, c("avg", "sum", "eop"), "aggregation", call = call)
  check_choice(frequency, c("d", "w", "bw", "m", "q", "sa", "a"), "frequency",
               null = TRUE, call = call)
}


#' Name the series in an error from FRED
#'
#' FRED says only "The series does not exist", which is no help when ten were
#' asked for.
#' @noRd
with_series <- function(sid, expr) {
  tryCatch(expr, fred_error_not_found = function(e) stop_series(e, sid),
           fred_error_request = function(e) stop_series(e, sid))
}

stop_series <- function(e, sid) {
  detail <- e$detail %||% "FRED gave no reason."
  no_vintages <- grepl("does not exist in ALFRED", detail, fixed = TRUE)
  missing <- inherits(e, "fred_error_not_found") && !no_vintages
  cli::cli_abort(
    c("FRED could not return series {.val {sid}}.",
      "x" = if (no_vintages) {
        "FRED's archive has no copy of it for the dates asked for."
      } else {
        "{detail}"
      },
      "i" = if (no_vintages) {
        "{.code fred_vintages(\"{sid}\")} lists the dates it has. Some series, such as {.val SP500}, have none."
      },
      "i" = if (missing) {
        "{.code fred_search(\"{sid}\", type = \"series_id\")} looks for similar IDs."
      }),
    class = c(if (no_vintages) "fred_error_no_vintage", class(e)[startsWith(class(e), "fred_error")]),
    call = NULL, detail = detail
  )
}


#' Ask FRED for observations, however many there are
#'
#' FRED gives at most 100,000 observations in one reply.
#' @noRd
fred_observations <- function(sid, ...) {
  with_series(sid, fred_fetch_all("series/observations", "observations",
                                  series_id = sid, ..., page_limit = 100000L))
}


#' Turn FRED's text values into numbers; "." means missing
#' @noRd
fred_number <- function(x) {
  x[x == "."] <- NA_character_
  num <- suppressWarnings(as.numeric(x))
  odd <- unique(x[is.na(num) & !is.na(x)])
  if (length(odd)) {
    cli::cli_abort("FRED sent {length(odd)} value{?s} that {?is/are} not a number: {.val {odd}}.",
                   class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
  num
}


#' Fetch observations for a single FRED series with caching.
#'
#' One value per date: the series as it stands today, or as it stood on one
#' day in the past (`realtime_start` equal to `realtime_end`).
#'
#' @noRd
fred_obs_one <- function(sid, units = "lin", aggregation = "avg",
                         frequency = NULL, from = NULL, to = NULL,
                         realtime_start = NULL, realtime_end = NULL,
                         cache = TRUE) {
  key <- fred_cache_key(sid, units, aggregation, frequency, from, to,
                        realtime_start, realtime_end)
  hit <- fred_cache_read(key, cache)
  if (!is.null(hit)) return(hit)

  obs <- fred_observations(
    sid, units = units, aggregation_method = aggregation,
    frequency = frequency, observation_start = from, observation_end = to,
    realtime_start = realtime_start, realtime_end = realtime_end
  )
  if (length(obs) == 0L) {
    cli::cli_warn("FRED has no observations of {.val {sid}} for the dates asked for.")
    return(NULL)
  }

  df <- data.frame(
    date = as.Date(vapply(obs, `[[`, character(1L), "date")),
    series_id = sid,
    value = fred_number(vapply(obs, `[[`, character(1L), "value")),
    stringsAsFactors = FALSE
  )
  if (!is.null(realtime_start)) {
    df$realtime_start <- as.Date(vapply(obs, `[[`, character(1L), "realtime_start"))
    df$realtime_end <- as.Date(vapply(obs, `[[`, character(1L), "realtime_end"))
  }
  fred_cache_write(df, key)
  df
}


#' Fetch observations for one or more FRED series
#'
#' The main function in the package. Downloads time series observations from
#' FRED and returns a tidy data frame. Multiple series can be fetched in a
#' single call, in either long or wide format.
#'
#' FRED supports server-side unit transformations via the `units` argument.
#' This avoids the need to compute growth rates or log transforms locally.
#' For readability you can pass `transform` instead of `units`:
#' \itemize{
#'   \item `"level"`, `"raw"`: levels (the default)
#'   \item `"diff"`, `"change"`: change from the previous period
#'   \item `"yoy_diff"`: change from one year ago
#'   \item `"qoq_pct"`, `"mom_pct"`, `"pop_pct"`: percent change from the
#'     previous period. The three are the same: on a daily series all give the
#'     change from the day before.
#'   \item `"yoy_pct"`: percent change from one year ago
#'   \item `"annualised"`, `"qoq_annualised"`: compounded annual rate of change
#'   \item `"log"`: natural log
#'   \item `"log_diff"`: continuously compounded rate of change
#'   \item `"log_diff_annualised"`: continuously compounded annual rate of
#'     change
#' }
#' Raw FRED `units` codes (`"lin"`, `"chg"`, `"ch1"`, `"pch"`, `"pc1"`,
#' `"pca"`, `"cch"`, `"cca"`, `"log"`) are also accepted. FRED rounds
#' transformed values to five decimal places.
#'
#' If FRED does not have one of the series, the call stops and says which. A
#' series with no observations in the date range gives a warning.
#'
#' @param series_id Character. One or more FRED series IDs (e.g. `"GDP"`,
#'   `c("GDP", "UNRATE", "CPIAUCSL")`). Case does not matter; results use
#'   capitals, as FRED does.
#' @param from Optional start date. Character (`"YYYY-MM-DD"`) or Date.
#' @param to Optional end date. Character (`"YYYY-MM-DD"`) or Date.
#' @param units Character. Raw FRED units code. Default `"lin"` (levels).
#'   Mutually exclusive with `transform`.
#' @param transform Character. Readable transformation name. See Details.
#' @param frequency Character. Frequency aggregation. One of `"d"` (daily),
#'   `"w"` (weekly), `"bw"` (biweekly), `"m"` (monthly), `"q"` (quarterly),
#'   `"sa"` (semiannual), `"a"` (annual), or `NULL` (native frequency,
#'   the default). It must not be finer than the series' own frequency.
#' @param aggregation Character. Aggregation method when `frequency` is
#'   specified. One of `"avg"` (default), `"sum"`, or `"eop"` (end of period).
#' @param format Character. `"long"` (default) returns one row per
#'   `(series_id, date)`. `"wide"` returns one row per date with one column
#'   per series, and `NA` where a series has no value for that date. Series of
#'   different frequencies are not aligned: a quarterly series has a value only
#'   in the first month of each quarter.
#' @param cache Logical. If `TRUE` (the default), results are cached locally
#'   and returned from the cache on subsequent calls for 24 hours, after
#'   which they are downloaded again (set `options(fred.cache_ttl = )` to a
#'   number of hours to change this). Set to `FALSE` to force a fresh
#'   download from the API.
#'
#' @return A `fred_tbl` (a `data.frame` subclass that prints with a
#'   one-line provenance header). In long format, columns are `date`,
#'   `series_id`, `value`. In wide format, columns are `date` plus one
#'   numeric column per series. Values FRED marks as missing are `NA`.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Single series
#'   gdp <- fred_series("GDP")
#'
#'   # Multiple series, long format
#'   macro <- fred_series(c("GDP", "UNRATE", "CPIAUCSL"))
#'
#'   # Multiple series, wide format
#'   macro_w <- fred_series(c("GDP", "UNRATE"), format = "wide")
#'
#'   # Readable transformation: year-on-year percent change
#'   gdp_growth <- fred_series("GDP", transform = "yoy_pct")
#'
#'   # Aggregate daily to monthly
#'   rates <- fred_series("DGS10", frequency = "m")
#' })
#' options(op)
#' }
fred_series <- function(series_id, from = NULL, to = NULL,
                        units = "lin", transform = NULL,
                        frequency = NULL, aggregation = "avg",
                        format = c("long", "wide"),
                        cache = TRUE) {
  series_id <- check_series_id(series_id)
  format <- match.arg(format)

  if (!is.null(transform)) {
    if (!identical(units, "lin")) {
      cli::cli_abort(c(
        "{.arg units} and {.arg transform} are mutually exclusive.",
        "i" = "Pass one or the other, not both."
      ))
    }
    units <- transform_to_units(transform)
  }
  check_obs_args(units, aggregation, frequency)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    fred_obs_one(sid, units = units, aggregation = aggregation,
                 frequency = frequency, from = from, to = to, cache = cache)
  })

  out <- if (format == "wide") pivot_to_wide(long, series_id) else long
  new_fred_tbl(out, query = list(
    series_id = series_id,
    units = units,
    transform = transform,
    frequency = frequency,
    aggregation = if (!is.null(frequency)) aggregation,
    from = from,
    to = to,
    format = format
  ))
}


#' Fetch each series in turn and stack the results
#'
#' @param extra Names of `Date` columns that an empty result needs too.
#' @noRd
fred_each <- function(series_id, fetch, extra = character(0L)) {
  results <- lapply(series_id, fetch)
  results <- results[!vapply(results, is.null, logical(1L))]
  if (length(results) == 0L) {
    empty <- data.frame(date = as.Date(character(0L)),
                        series_id = character(0L),
                        value = numeric(0L),
                        stringsAsFactors = FALSE)
    empty[extra] <- rep(list(as.Date(character(0L))), length(extra))
    return(empty)
  }
  long <- do.call(rbind, results)
  rownames(long) <- NULL
  attr(long, "archive_start") <- NULL
  long
}


#' Get metadata for a FRED series
#'
#' Returns descriptive information about a series, including its title, units,
#' frequency, seasonal adjustment, and notes.
#'
#' @param series_id Character. A single FRED series ID.
#'
#' @return A data frame with one row: `id`, `title`, `observation_start` and
#'   `observation_end` (dates), `frequency`, `units`, `seasonal_adjustment`,
#'   `last_updated` (a time, US Central), `popularity` (a number from 0 to
#'   100), `notes` and others, named as in FRED's reply.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_info("GDP")
#' })
#' options(op)
#' }
fred_info <- function(series_id) {
  series_id <- check_series_id(series_id, single = TRUE)
  resp <- with_series(series_id, fred_request("series", series_id = series_id))
  if (length(resp[["seriess"]]) == 0L) {
    cli::cli_abort("Series {.val {series_id}} not found.",
                   class = c("fred_error_not_found", "fred_error"))
  }
  list_to_df(resp[["seriess"]])
}


#' Get vintage dates for a FRED series
#'
#' Returns the dates on which FRED received new or revised data for a series:
#' the dates [fred_as_of()] can tell apart. The first is the start of FRED's
#' archive for the series, which is often long after the series itself began.
#'
#' @param series_id Character. A single FRED series ID.
#'
#' @return A data frame with columns `series_id` and `vintage_date`.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_vintages("GDP")
#' })
#' options(op)
#' }
fred_vintages <- function(series_id) {
  series_id <- check_series_id(series_id, single = TRUE)
  dates <- with_series(series_id, fred_fetch_all(
    "series/vintagedates", "vintage_dates", series_id = series_id,
    page_limit = 10000L
  ))
  data.frame(
    series_id = rep(series_id, length(dates)),
    vintage_date = as.Date(as.character(unlist(dates))),
    stringsAsFactors = FALSE
  )
}
