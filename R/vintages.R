# Past versions of a series, from ALFRED, FRED's archive.
#
# FRED can send every version of a series at once, with the days on which each
# value stood, but only as levels, for at most 2,000 versions at a time, and at
# the series' own frequency. It can send growth rates for many versions too
# (output_type 2), but slowly: on 29 December 2026 it gave up after a minute on
# 200 versions of GDPC1. So growth rates are worked out here, from the levels.

#' List the dates on which a series changed
#'
#' Each date is a day on which FRED received new or revised figures for the
#' series. Between two of them, [fred_as_of()] gives the same answer.
#'
#' The first date is the start of FRED's archive of the series, which is often
#' long after the series itself begins: for `GDP` the figures start in 1947 and
#' the archive in December 1991. Some series, such as `SP500`, have no archive,
#' and that is an error.
#'
#' @inheritParams fred_info
#'
#' @return A data frame with the columns `series_id` and `vintage_date`
#'   (`Date`), earliest first.
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' try({
#'   tail(fred_vintages("GDP"))
#' })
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


#' Get a series as it stood on a past date
#'
#' Economic figures are revised after they are published. `fred_as_of()` gives
#' the figures that were in FRED at the end of a given day: what a forecaster or
#' a policymaker could see then.
#'
#' A date between two releases gives the series as the earlier one left it. A
#' date before FRED's archive of the series starts is an error;
#' [fred_vintages()] lists the dates there are.
#'
#' To compare several dates, stack them:
#'
#' ```r
#' days <- c("2020-04-30", "2020-07-31", "2021-01-31")
#' panel <- do.call(rbind, lapply(days, function(d) fred_as_of("GDP", d)))
#' ```
#'
#' `realtime_start` then says which date a row belongs to, and `plot(panel)`
#' draws a line for each.
#'
#' @inheritParams fred_series
#' @param date The past date: a `Date` or a `"YYYY-MM-DD"` string.
#' @param units FRED's code for a transformation, as in [fred_series()]. Default
#'   `"lin"`, for none. Growth rates use only the figures of that day.
#'
#' @return A data frame of class `fred_tbl` with the columns `date`,
#'   `series_id`, `value`, `realtime_start` and `realtime_end`. The last two both
#'   hold the date you asked for.
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # GDP as it looked on 1 March 2020
#'   gdp_2020 <- fred_as_of("GDP", "2020-03-01")
#' })
#' options(op)
#' }
fred_as_of <- function(series_id, date, from = NULL, to = NULL,
                       units = "lin", frequency = NULL, aggregation = "avg",
                       cache = TRUE) {
  series_id <- check_series_id(series_id)
  if (missing(date) || is.null(date)) {
    cli::cli_abort("{.arg date} is missing. Give the past date, such as {.val 2020-03-01}.")
  }
  date <- check_date(date, "date")
  check_obs_args(units, aggregation, frequency, cache)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    fred_obs_one(sid, units = units, aggregation = aggregation,
                 frequency = frequency, from = from, to = to,
                 vintage = date, cache = cache)
  }, extra = c("realtime_start", "realtime_end"))
  if (!is.null(frequency)) {
    say_unfinished(long, frequency, aggregation, today = as.Date(date))
    say_short(long, frequency, today = as.Date(date))
  }
  attr(long, "newest") <- NULL

  new_fred_tbl(long, query = list(
    series_id = series_id,
    units = units,
    frequency = frequency,
    aggregation = if (!is.null(frequency)) aggregation,
    from = from,
    to = to,
    vintage = date
  ))
}


#' Get the first figure published for each date
#'
#' The first number ever published for each observation, before any revision, and
#' the day it came out. Set it beside [fred_series()], which gives today's
#' figures, to see how much a series is revised.
#'
#' FRED's archive of a series often starts long after the series does. For
#' observations published before that, the first figure is not known. They are
#' returned as they first appear in the archive, with a warning that says how
#' many there are. Set `from` to leave them out.
#'
#' With `units` such as `"pca"`, each value is the growth rate from the figures
#' of that day. It is worked out here, with FRED's own formulas and rounding.
#'
#' Levels change when a series moves to a new base year: compare growth rates,
#' not levels, over a long period.
#'
#' @inheritParams fred_as_of
#' @param frequency,aggregation Not available here, because FRED cannot change
#'   the frequency of first figures. Anything but `NULL` for `frequency` is an
#'   error.
#'
#' @return A data frame of class `fred_tbl` with the columns `date`,
#'   `series_id`, `value`, `realtime_start` and `realtime_end`: the day the first
#'   figure came out, and the last day it stood (`9999-12-31` if it still does).
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Real GDP growth as first announced, at an annual rate
#'   first <- fred_first_release("GDPC1", from = "2018-01-01", units = "pca")
#' })
#' options(op)
#' }
fred_first_release <- function(series_id, from = NULL, to = NULL,
                               units = "lin", frequency = NULL,
                               aggregation = "avg", cache = TRUE) {
  series_id <- check_series_id(series_id)
  if (!is.null(frequency)) {
    cli::cli_abort(c(
      "{.arg frequency} cannot be used here: FRED cannot change the frequency of first figures.",
      "i" = "Use {.fn fred_as_of} with {.arg frequency} for the dates you need."
    ))
  }
  check_obs_args(units, aggregation, frequency, cache)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    h <- fred_history(sid, units = units, from = from, to = to, cache = cache)
    if (is.null(h)) return(NULL)
    archive_start <- attr(h, "archive_start")
    known_from <- attr(h, "known_from")
    # The first number published. A date FRED first marked as missing and
    # filled in later was first released when it was filled in.
    h <- h[order(h$date, is.na(h$value), h$realtime_start), , drop = FALSE]
    h <- h[!duplicated(h$date), , drop = FALSE]

    early <- !is.na(h$value) & h$date < known_from
    if (any(early)) {
      n <- sum(early)
      last <- format(max(h$date[early]))
      cli::cli_warn(c(
        "The first figure is not known for {n} observation{?s} of {.val {sid}}, up to {last}.",
        "i" = "FRED's archive of the series starts on {format(archive_start)}, so {cli::qty(n)}{?it is/they are} given as {?it/they} first appeared there."
      ))
    }
    h
  }, extra = c("realtime_start", "realtime_end"))

  new_fred_tbl(long, query = list(
    series_id = series_id,
    units = units,
    from = from,
    to = to,
    vintage = "first_release"
  ))
}


#' Every value one series has had, and when each stood
#'
#' @return A data frame with `date`, `series_id`, `value`, `realtime_start`
#'   and `realtime_end`, or `NULL` if there are no observations. Attributes:
#'   `archive_start`, the first day of FRED's archive, and `known_from`, the
#'   first observation date for which the archive has the first figure.
#' @noRd
fred_history <- function(sid, units, from, to, cache) {
  key <- fred_cache_key(sid, units, "avg", NULL, from, to, "first", "now")
  h <- fred_cached(key, cache, what = sprintf("the history of \"%s\"", sid), download = function() {
    vintages <- fred_vintages(sid)$vintage_date
    first <- seq(1L, length(vintages), by = fred_vintage_chunk)
    start <- vintages[first]
    end <- c(start[-1L] - 1, as.Date("9999-12-31"))
    # Growth on a year before needs the year before
    lead <- if (units != "lin" && !is.null(from)) format(as.Date(from) - 400) else from

    parts <- lapply(seq_along(first), function(i) {
      obs <- fred_observations(
        sid, units = "lin", observation_start = lead, observation_end = to,
        realtime_start = start[i], realtime_end = end[i], output_type = 1L
      )
      if (length(obs) == 0L) return(NULL)
      data.frame(date = as.Date(fred_field(obs, "date")),
                 value = fred_number(fred_field(obs, "value")),
                 realtime_start = as.Date(fred_field(obs, "realtime_start")),
                 realtime_end = as.Date(fred_field(obs, "realtime_end")))
    })
    h <- do.call(rbind, parts)
    if (is.null(h)) return(NULL)
    h <- .join_runs(h, start[-1L])
    if (units != "lin") h <- .growth_runs(h, units, .per_year(sid, units))
    if (!is.null(from)) h <- h[h$date >= as.Date(from), , drop = FALSE]
    if (nrow(h) == 0L) return(NULL)
    h <- data.frame(date = h$date, series_id = sid, value = h$value,
                    realtime_start = h$realtime_start,
                    realtime_end = h$realtime_end, stringsAsFactors = FALSE)
    attr(h, "archive_start") <- vintages[1L]
    attr(h, "known_from") <- .known_from(sid, vintages[1L])
    h
  })
  if (is.null(h)) warn_no_observations(sid)
  h
}

# How many versions to ask for at once. FRED sends at most 2,000, and counts the
# last day asked for as one more if the series did not change on it.
fred_vintage_chunk <- 1999L


#' The first observation date whose first figure is in the archive
#'
#' What the archive held on its first day had been published by then. So had
#' anything older that was put in later: FRED added real GDP for 1947 to 1958 in
#' 1992, a year after its archive of `GDPC1` starts.
#' @noRd
.known_from <- function(sid, archive_start) {
  obs <- fred_observations(sid, sort_order = "desc", limit = 100L,
                           realtime_start = archive_start, realtime_end = archive_start)
  held <- which(!is.na(fred_number(fred_field(obs, "value"))))
  if (length(held) == 0L) return(as.Date("0001-01-01"))
  as.Date(fred_field(obs, "date"))[held[1L]] + 1
}


#' Observations in a year, for FRED's growth rates
#'
#' The numbers are FRED's: a daily series has 260 a year, or 365 if it has
#' weekends too.
#' @noRd
.per_year <- function(sid, units) {
  if (!units %in% c("ch1", "pc1", "pca", "cca")) return(1L)
  info <- fred_info(sid)
  n <- c(A = 1L, SA = 2L, Q = 4L, M = 12L, BW = 26L, W = 52L, D = 260L)[info$frequency_short]
  if (grepl("7-Day", info$frequency, fixed = TRUE)) n <- 365L
  if (is.na(n)) {
    cli::cli_abort("{.arg units} cannot be {.val {units}} for {.val {sid}}, whose frequency is {.val {info$frequency}}.",
                   call = NULL)
  }
  unname(n)
}


#' Turn the levels that stood on each day into the growth rates that stood
#'
#' A growth rate changes when either of its two levels is revised.
#'
#' @param h Levels: `date`, `value`, `realtime_start` and `realtime_end`, sorted
#'   by date and then by day.
#' @param units FRED's code.
#' @param per_year Observations in a year.
#' @noRd
.growth_runs <- function(h, units, per_year) {
  lag <- if (units %in% c("ch1", "pc1")) per_year else if (units == "log") 0L else 1L
  value <- h$value
  start <- as.numeric(h$realtime_start)
  end <- as.numeric(h$realtime_end)
  dates <- unique(h$date)
  rows <- split(seq_along(value), match(h$date, dates))
  # The row that stood on each day, or NA
  standing <- function(k, day) {
    j <- findInterval(day, start[k])
    j[j == 0L] <- NA
    j[which(day > end[k][j])] <- NA
    k[j]
  }

  runs <- lapply(seq_along(rows), function(i) {
    now <- rows[[i]]
    before <- if (i > lag) rows[[i - lag]] else integer(0L)
    day <- sort(unique(c(start[now], end[now] + 1, start[before], end[before] + 1)))
    day <- day[day >= start[now[1L]] & day <= max(end[now])]
    here <- standing(now, day)
    g <- .growth(value[here], value[standing(before, day)], units, per_year)
    n <- length(day)
    same <- is.na(here[-1L]) == is.na(here[-n]) & .same_value(g[-1L], g[-n])
    first <- which(c(TRUE, !same))
    last <- c(day[first[-1L]] - 1, max(end[now]))
    keep <- !is.na(here[first])
    list(date = rep(dates[i], sum(keep)), value = g[first][keep],
         from = day[first][keep], to = last[keep])
  })
  column <- function(name) unlist(lapply(runs, `[[`, name))
  data.frame(date = as.Date(column("date")), value = column("value"),
             realtime_start = as.Date(column("from")), realtime_end = as.Date(column("to")))
}


#' FRED's growth formulas, with its rounding
#'
#' From <https://fred.stlouisfed.org/docs/api/fred/series_observations.html>.
#' @param x,p The level, and the level before it or a year before it.
#' @noRd
.growth <- function(x, p, units, per_year) {
  if (units %in% c("pch", "pc1", "pca")) p[which(p == 0)] <- NA
  if (units %in% c("log", "cch", "cca")) {
    x[which(x <= 0)] <- NA
    p[which(p <= 0)] <- NA
  }
  round(switch(
    units,
    chg = , ch1 = x - p,
    pch = , pc1 = 100 * (x / p - 1),
    pca = 100 * ((x / p)^per_year - 1),
    log = log(x),
    cch = 100 * (log(x) - log(p)),
    cca = 100 * per_year * (log(x) - log(p))
  ), 5L)
}


#' Join a value that was cut in two where one request ended and the next began
#' @noRd
.join_runs <- function(h, cuts) {
  h <- h[order(h$date, h$realtime_start), , drop = FALSE]
  n <- nrow(h)
  if (length(cuts) && n > 1L) {
    prev <- seq_len(n - 1L)
    joins <- h$realtime_start[-1L] %in% cuts & h$date[-1L] == h$date[prev] &
      h$realtime_start[-1L] == h$realtime_end[prev] + 1 &
      .same_value(h$value[-1L], h$value[prev])
    from <- which(c(TRUE, !joins))
    to <- c(from[-1L] - 1L, n)
    end <- h$realtime_end[to]
    h <- h[from, , drop = FALSE]
    h$realtime_end <- end
  }
  rownames(h) <- NULL
  h
}


#' @noRd
.same_value <- function(a, b) (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
