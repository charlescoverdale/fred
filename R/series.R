# Observations and descriptions of a series

#' Download one or more FRED series
#'
#' The main function in the package. Give it series IDs and it returns a data
#' frame with a row for each date.
#'
#' FRED can transform a series before sending it, so there is no need to work
#' out growth rates yourself. Use a name in `transform` or FRED's own code in
#' `units`, not both:
#'
#' | `transform` | `units` | Gives |
#' |---|---|---|
#' | `"level"`, `"raw"` | `"lin"` | The series as it is (the default) |
#' | `"diff"`, `"change"` | `"chg"` | Change from the period before |
#' | `"yoy_diff"` | `"ch1"` | Change from a year before |
#' | `"pop_pct"`, `"qoq_pct"`, `"mom_pct"` | `"pch"` | Percent change from the period before |
#' | `"yoy_pct"` | `"pc1"` | Percent change from a year before |
#' | `"annualised"`, `"qoq_annualised"` | `"pca"` | Percent change from the period before, compounded to an annual rate |
#' | `"log"` | `"log"` | Natural log |
#' | `"log_diff"` | `"cch"` | 100 times the change in the log |
#' | `"log_diff_annualised"` | `"cca"` | The same, at an annual rate |
#'
#' The period is the series' own: on a daily series, `"mom_pct"` is the change
#' from the day before. FRED rounds transformed values to five decimal places.
#'
#' If FRED does not have one of the series, the call stops and says which. A
#' series with no observations between the dates asked for gives a warning.
#'
#' @param series_id One or more FRED series IDs, such as `"GDP"` or
#'   `c("GDP", "UNRATE", "CPIAUCSL")`. Case does not matter; results use
#'   capitals, as FRED does.
#' @param from,to Optional first and last date: a `Date` or a `"YYYY-MM-DD"`
#'   string. FRED includes the period that `from` falls in, so the first row can
#'   have an earlier date: a quarterly series from `2026-06-15` starts on
#'   `2026-04-01`.
#' @param units FRED's code for a transformation. Default `"lin"`, for none.
#' @param transform A readable name for a transformation: see Details.
#' @param frequency A lower frequency to turn the series into: `"d"` (daily),
#'   `"w"` (weekly), `"bw"` (every two weeks), `"m"` (monthly), `"q"`
#'   (quarterly), `"sa"` (twice a year) or `"a"` (annual). `NULL`, the default,
#'   keeps the series' own. A higher frequency is an error. For a daily or weekly
#'   series, FRED fills in the newest period once most of its figures are in. A
#'   message says so if that period is not over, or if it is over but its last
#'   figures do not seem to be out yet. After a bank holiday that can be a false
#'   alarm. For a monthly or quarterly series the newest period is `NA` until all of
#'   it is in. Projections, which run past today, get no message.
#'   Missing values within a period are skipped.
#' @param aggregation How to combine the values when `frequency` is given:
#'   `"avg"` (average, the default), `"sum"` or `"eop"` (the last value of the
#'   period).
#' @param format `"long"` (the default) gives a row for each series and date.
#'   `"wide"` gives a row for each date and a column for each series, with `NA`
#'   where a series has no value. A quarterly series beside a monthly one has a
#'   value only in the first month of each quarter.
#' @param cache `TRUE` (the default) uses the copy on your computer if it is less
#'   than 24 hours old. `FALSE` downloads the data again and replaces that copy.
#'   See [clear_cache()].
#'
#' @return A data frame of class `fred_tbl`, which prints with a line on top that
#'   says what it holds. Long: `date` (`Date`), `series_id` and `value`. Wide:
#'   `date` and a numeric column for each series. A value that FRED marks as
#'   missing is `NA`. FRED dates a period by its first day, so `2026-07-01` is
#'   the third quarter of 2026 in a quarterly series.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   gdp <- fred_series("GDP")
#'
#'   # Several series, a column for each
#'   macro <- fred_series(c("GDP", "UNRATE"), format = "wide")
#'
#'   # Percent change on a year earlier
#'   gdp_growth <- fred_series("GDP", transform = "yoy_pct")
#'
#'   # The monthly average of a daily series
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
  format <- check_format(format, c("long", "wide"))
  if (!is.null(transform)) {
    if (!identical(units, "lin")) {
      cli::cli_abort("Give {.arg units} or {.arg transform}, not both.")
    }
    units <- transform_to_units(transform)
  }
  check_obs_args(units, aggregation, frequency, cache)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    fred_obs_one(sid, units = units, aggregation = aggregation,
                 frequency = frequency, from = from, to = to, cache = cache)
  })

  if (!is.null(frequency)) {
    say_unfinished(long, frequency, aggregation)
    say_short(long, frequency)
  }
  attr(long, "newest") <- NULL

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


#' Say if the newest period of a series at a lower frequency is not over
#'
#' FRED sends the average, sum or last value of the days so far, and nothing in
#' its reply marks it. Weeks are dated by their last day, other periods by their
#' first. A series with a period that starts after today is a projection, so its
#' newest period is not cut short.
#' @noRd
say_unfinished <- function(df, frequency, aggregation, today = Sys.Date()) {
  if (frequency == "d") return(invisible())
  df <- df[!is.na(df$value), , drop = FALSE]
  days <- c(w = 6, bw = 13)[frequency]
  starts <- if (is.na(days)) df$date else df$date - days
  open <- setdiff(df$series_id[period_end(df$date, frequency) >= today],
                  df$series_id[starts > today])
  if (length(open)) {
    how <- c(avg = "average", sum = "sum", eop = "last value")[[aggregation]]
    cli::cli_inform(c("i" = "The newest period of {.val {open}} was not over{if (today < Sys.Date()) ' on that day'}: it is the {how} of the data FRED {if (today < Sys.Date()) 'had' else 'has'} so far."))
  }
}


#' The last day of a period, from the date FRED gives it
#' @noRd
period_end <- function(date, frequency) {
  months <- c(m = 1L, q = 3L, sa = 6L, a = 12L)[frequency]
  if (is.na(months)) return(date)
  at <- as.POSIXlt(date)
  n <- at$year * 12L + at$mon + months
  as.Date(sprintf("%04d-%02d-01", as.integer(1900L + n %/% 12L), as.integer(n %% 12L + 1L))) - 1
}


#' Say if the newest period is over but its last figures are not in
#'
#' A month of weekly jobless claims is over on the 30th, and its last week is
#' published days later. Until then FRED sends the sum of the weeks it has, and
#' again nothing marks it. So the date of the series' newest figure is saved with
#' the data, and this works out if another was due within the period. A bank
#' holiday at the end of a period looks the same as a missing day, until the next
#' figure is out, which is why the message says "may".
#' @noRd
say_short <- function(df, frequency, today = Sys.Date()) {
  if (frequency == "d") return(invisible())
  newest <- attr(df, "newest")
  df <- df[!is.na(df$value), , drop = FALSE]
  short <- unknown <- character(0L)
  for (sid in unique(df$series_id)) {
    end <- max(period_end(df$date[df$series_id == sid], frequency))
    last <- newest[[sid]]
    if (end >= today) next
    if (is.null(last)) {
      unknown <- c(unknown, sid)
    } else if (isTRUE(next_due(last$date, last$frequency) <= end)) {
      short <- c(short, sprintf(
        "The newest period of \"%s\" may be incomplete: it ends on %s, and the newest figure in it is for %s.",
        sid, format(end), format(last$date)
      ))
    }
  }
  if (length(short)) cli::cli_inform(stats::setNames(cli_text(short), rep("i", length(short))))
  if (length(unknown)) {
    cli::cli_inform(c("i" = "Could not check that the newest period of {.val {unknown}} is complete."))
  }
}

# Braces mean code to cli
cli_text <- function(x) gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)


#' The date of a series' newest observation, and how often it comes
#'
#' `NULL` if FRED does not say: the data are still worth having.
#' @noRd
fred_newest <- function(sid, vintage = NULL) {
  tryCatch({
    x <- fred_request("series", series_id = sid, realtime_start = vintage,
                      realtime_end = vintage)[["seriess"]]
    list(date = as.Date(fred_field(x, "observation_end")), frequency = fred_field(x, "frequency"))
  }, fred_error = function(e) NULL)
}


#' The day the next observation of a daily or weekly series is for
#'
#' `NA` for a lower frequency: FRED leaves an incomplete period of those empty.
#' @param frequency FRED's words for it, such as `"Weekly, Ending Saturday"`.
#' @noRd
next_due <- function(date, frequency) {
  if (grepl("^Daily, 7-Day", frequency)) return(date + 1)
  if (grepl("^Daily", frequency)) {
    ahead <- date + 1:3
    return(ahead[!as.POSIXlt(ahead)$wday %in% c(0L, 6L)][1L])
  }
  date + if (grepl("^Weekly", frequency)) 7 else if (grepl("^Biweekly", frequency)) 14 else NA
}


#' Describe a FRED series
#'
#' Gives the title, units, frequency, dates and notes of a series.
#'
#' @param series_id A single FRED series ID.
#'
#' @return A data frame with one row and the columns `id`, `realtime_start`,
#'   `realtime_end`, `title`, `observation_start`, `observation_end`,
#'   `frequency`, `frequency_short`, `units`, `units_short`,
#'   `seasonal_adjustment`, `seasonal_adjustment_short`, `last_updated` (a time,
#'   US Central), `popularity` (0 to 100) and `notes`, which is `NA` if FRED has
#'   none.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' try({
#'   info <- fred_info("GDPC1")
#'   info$title
#'   info$units
#' })
#' }
fred_info <- function(series_id) {
  series_id <- check_series_id(series_id, single = TRUE)
  resp <- with_series(series_id, fred_request("series", series_id = series_id))
  if (length(resp[["seriess"]]) != 1L) {
    cli::cli_abort(
      c("FRED sent no description of {.val {series_id}}.",
        "i" = "The FRED API may have changed. Try again later."),
      class = c("fred_error_upstream", "fred_error"), call = NULL
    )
  }
  list_to_df(resp[["seriess"]], fred_cols$info)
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
  attr(long, "archive_start") <- attr(long, "known_from") <- NULL
  # For say_short(), which the callers use and then take this off
  attr(long, "newest") <- stats::setNames(lapply(results, attr, "newest"),
                                          vapply(results, function(x) x$series_id[1L], character(1L)))
  long
}


#' Observations of one series, from the cache or from FRED
#'
#' One value per date: the series as it stands today, or as it stood on one
#' day in the past (`vintage`).
#' @noRd
fred_obs_one <- function(sid, units = "lin", aggregation = "avg",
                         frequency = NULL, from = NULL, to = NULL,
                         vintage = NULL, cache = TRUE) {
  key <- fred_cache_key(sid, units, aggregation, frequency, from, to,
                        vintage, vintage)
  out <- fred_cached(key, cache, what = sprintf("the series \"%s\"", sid), download = function() {
    # First, so that a figure that comes out in between is never missed
    newest <- if (!is.null(frequency) && frequency != "d") fred_newest(sid, vintage)
    obs <- fred_observations(
      sid, units = units, aggregation_method = aggregation,
      frequency = frequency, observation_start = from, observation_end = to,
      realtime_start = vintage, realtime_end = vintage
    )
    if (length(obs) == 0L) return(NULL)
    df <- data.frame(
      date = as.Date(fred_field(obs, "date")),
      series_id = sid,
      value = fred_number(fred_field(obs, "value")),
      stringsAsFactors = FALSE
    )
    if (!is.null(vintage)) {
      df$realtime_start <- as.Date(fred_field(obs, "realtime_start"))
      df$realtime_end <- as.Date(fred_field(obs, "realtime_end"))
    }
    # In the same file as the data, so that the two never disagree
    attr(df, "newest") <- newest
    df
  })
  if (is.null(out)) warn_no_observations(sid)
  out
}


#' @noRd
warn_no_observations <- function(sid) {
  cli::cli_warn("FRED has no observations of {.val {sid}} for the dates asked for.")
}


#' Name the saved copy of one request
#'
#' @param first,last The first and last day of the period the data are from, if
#'   not today.
#' @noRd
fred_cache_key <- function(sid, units, aggregation, frequency, from, to,
                           first = NULL, last = NULL) {
  paste0("obs_", utils::URLencode(sid, reserved = TRUE),
         "_", units, "_", aggregation,
         if (!is.null(frequency)) paste0("_", frequency),
         if (!is.null(from)) paste0("_from_", from),
         if (!is.null(to)) paste0("_to_", to),
         if (!is.null(first)) paste0("_rt", first, "-", last))
}


#' Ask FRED for observations, however many there are
#'
#' FRED gives at most 100,000 observations in one reply.
#' @noRd
fred_observations <- function(sid, ...) {
  with_series(sid, fred_fetch_all("series/observations", "observations",
                                  series_id = sid, ..., page_limit = 100000L))
}


#' One field of every record in a reply
#' @noRd
fred_field <- function(items, name) {
  x <- lapply(items, `[[`, name)
  if (any(lengths(x) != 1L)) {
    cli::cli_abort(
      c("FRED sent observations without {.field {name}}.",
        "i" = "The FRED API may have changed. Please report this at {.url https://github.com/charlescoverdale/fred/issues}."),
      class = c("fred_error_upstream", "fred_error"), call = NULL
    )
  }
  as.character(unlist(x))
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
        "FRED's archive has no copy of it for the dates asked for, or there is no such series."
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


#' Turn a readable name for a transformation into FRED's code
#' @noRd
transform_to_units <- function(transform, call = parent.frame()) {
  mapping <- c(
    level                = "lin",
    raw                  = "lin",
    diff                 = "chg",
    change               = "chg",
    yoy_diff             = "ch1",
    qoq_pct              = "pch",
    mom_pct              = "pch",
    pop_pct              = "pch",
    yoy_pct              = "pc1",
    annualised           = "pca",
    qoq_annualised       = "pca",
    log                  = "log",
    log_diff             = "cch",
    log_diff_annualised  = "cca"
  )
  check_choice(transform, names(mapping), "transform", call = call)
  unname(mapping[transform])
}


#' Give each series a column
#'
#' @param series_id The series asked for, in order. One with no observations
#'   still gets a column, of `NA`.
#' @noRd
pivot_to_wide <- function(df, series_id) {
  wide <- data.frame(date = sort(unique(df$date)))
  for (sid in series_id) {
    one <- df[df$series_id == sid, , drop = FALSE]
    wide[[sid]] <- one$value[match(wide$date, one$date)]
  }
  wide
}
