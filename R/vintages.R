# Real-time and vintage data helpers, built on ALFRED, FRED's archive.
#
# FRED offers three ways to ask for more than one vintage, each with limits
# that shape the code here:
# - output_type 1 gives one row for each value and the days it stood for, but
#   only for levels, and for at most 2,000 vintages at a time;
# - output_type 2 gives a column for each vintage, with any `units`;
# - neither can change the frequency. Only a single vintage can.

#' Fetch a series as it appeared on a given vintage date
#'
#' Returns the values that were available in FRED on `date`, before any
#' subsequent revisions. This is the standard real-time data access pattern.
#' Useful for backtesting forecasting models against the data that was
#' actually available at the time, not the revised series we see today.
#'
#' A date between two releases gives the series as the earlier one left it.
#' Dates before FRED's archive of a series begins are an error; see
#' [fred_vintages()]. Results are cached separately from the latest vintage,
#' so `fred_series("GDP")` and `fred_as_of("GDP", "2020-01-15")` never mix.
#'
#' @param series_id Character. One or more FRED series IDs.
#' @param date Character or Date. The vintage date (`"YYYY-MM-DD"`).
#' @param from,to Optional observation date range.
#' @param units Character. Raw FRED units code. Default `"lin"` (levels). See
#'   [fred_series()] for the codes. Growth rates use only the data of the same
#'   vintage.
#' @param frequency,aggregation Optional frequency aggregation arguments
#'   (see [fred_series()]).
#' @param cache Logical. Cache results locally for 24 hours (see the
#'   `cache` argument of [fred_series()]). Default `TRUE`.
#'
#' @return A `fred_tbl` with columns `date`, `series_id`, `value`,
#'   `realtime_start`, `realtime_end`. The last two both hold the vintage
#'   date.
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
  if (is.null(date)) cli::cli_abort("{.arg date} must be a single date.")
  date <- check_date(date, "date")
  check_obs_args(units, aggregation, frequency)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    fred_obs_one(sid, units = units, aggregation = aggregation,
                 frequency = frequency, from = from, to = to,
                 realtime_start = date, realtime_end = date, cache = cache)
  }, extra = c("realtime_start", "realtime_end"))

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


#' Fetch the first-release ("real-time") version of a series
#'
#' Returns the first value published for each observation date, with no
#' subsequent revisions. Useful when you want a clean comparison between what
#' policymakers saw at the time versus what the data look like after
#' revisions.
#'
#' FRED's archive of a series often starts long after the series does: for
#' real GDP the data begin in 1947, the archive in December 1991. For
#' observations published before the archive starts, the first release is not
#' known. They are returned as they stood on the archive's first day, with a
#' warning that says how many there are. Set `from` to leave them out.
#'
#' With `units` other than `"lin"`, each value is the growth rate (or other
#' transformation) computed from the vintage in which the observation first
#' appeared, as it was reported on the day.
#'
#' @inheritParams fred_as_of
#' @param frequency Not available here, because FRED changes frequency one
#'   vintage at a time. Anything but `NULL` is an error. Use [fred_as_of()] or
#'   [fred_real_time_panel()] with `frequency`.
#' @param aggregation Not used.
#'
#' @return A `fred_tbl` with columns `date`, `series_id`, `value`,
#'   `realtime_start` and `realtime_end`: the days on which that first value
#'   was published and last stood (`9999-12-31` if it still stands).
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Initial-release GDP, never revised
#'   gdp_first <- fred_first_release("GDP", from = "2018-01-01")
#'
#'   # Real GDP growth as first announced, at an annual rate
#'   growth_first <- fred_first_release("GDPC1", from = "2018-01-01",
#'                                      units = "pca")
#' })
#' options(op)
#' }
fred_first_release <- function(series_id, from = NULL, to = NULL,
                               units = "lin", frequency = NULL,
                               aggregation = "avg", cache = TRUE) {
  series_id <- check_series_id(series_id)
  check_obs_args(units, aggregation, frequency)
  check_no_frequency(frequency)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    h <- fred_history(sid, units = units, from = from, to = to, cache = cache)
    if (is.null(h)) return(NULL)
    start <- attr(h, "archive_start")
    # The first number published. A date FRED first marked as missing and
    # filled in later was first released when it was filled in.
    h <- h[order(h$date, is.na(h$value), h$realtime_start), , drop = FALSE]
    h <- h[!duplicated(h$date), , drop = FALSE]

    early <- !is.na(h$value) & h$realtime_start == start
    if (any(early)) {
      n <- sum(early)
      last <- format(max(h$date[early]))
      cli::cli_warn(c(
        "The first release is not known for {n} observation{?s} of {.val {sid}}, up to {last}.",
        "i" = "FRED's archive of the series starts on {format(start)}, so {?it is/they are} given as {?it/they} stood that day."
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


#' Fetch every vintage of a series
#'
#' Returns the full revision history: one row for each value an observation
#' has had, with the days between which that value stood. The rows whose
#' `realtime_end` is `9999-12-31` are the series as it is today.
#'
#' The history starts with FRED's archive of the series (see
#' [fred_vintages()]), which is often long after the series began.
#'
#' A long history can be large. FRED is slowest for `units` other than
#' `"lin"`, where a daily series can take several minutes. Narrow the dates
#' with `from` and `to`.
#'
#' For levels, a change of base year counts as a new value. The whole of
#' `GDPC1` changed in September 2023, when it moved from 2012 to 2017 dollars.
#' Growth rates (`units = "pch"`, `"pc1"` or `"pca"`) are not affected.
#'
#' @inheritParams fred_first_release
#'
#' @return A `fred_tbl` with columns `date`, `series_id`, `value`,
#'   `realtime_start` and `realtime_end`, sorted by date and then by when each
#'   value was published.
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Every value published for each quarter since 2020
#'   gdp_vint <- fred_all_vintages("GDP", from = "2020-01-01")
#' })
#' options(op)
#' }
fred_all_vintages <- function(series_id, from = NULL, to = NULL,
                              units = "lin", frequency = NULL,
                              aggregation = "avg", cache = TRUE) {
  series_id <- check_series_id(series_id)
  check_obs_args(units, aggregation, frequency)
  check_no_frequency(frequency)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    fred_history(sid, units = units, from = from, to = to, cache = cache)
  }, extra = c("realtime_start", "realtime_end"))

  new_fred_tbl(long, query = list(
    series_id = series_id,
    units = units,
    from = from,
    to = to,
    output_type = 2
  ))
}


#' Fetch a real-time panel of a series across selected vintages
#'
#' Returns the series as it stood on each of a chosen set of dates: the same
#' as calling [fred_as_of()] once for each date and stacking the results.
#' Instead of asking for every revision (potentially huge), you ask for only
#' the snapshots you care about, e.g. quarterly vintages aligned to GDP
#' release dates.
#'
#' Every snapshot is complete. An observation that was the same on two of the
#' dates appears twice, once for each.
#'
#' @param series_id Character. One or more FRED series IDs.
#' @param vintages Character or Date vector. Vintage dates to fetch. They need
#'   not be release dates.
#' @param from,to Optional observation date range.
#' @param units Character. Raw FRED units code. Default `"lin"`.
#' @param frequency,aggregation Optional frequency aggregation arguments
#'   (see [fred_series()]). With `frequency`, FRED is asked once for each
#'   vintage.
#' @param cache Logical. Cache results locally for 24 hours (see the
#'   `cache` argument of [fred_series()]). Default `TRUE`.
#'
#' @return A `fred_tbl` with columns `date`, `series_id`, `value`,
#'   `vintage_date`, `realtime_start` and `realtime_end`. `vintage_date` says
#'   which snapshot a row belongs to; the last two repeat it, as in
#'   [fred_as_of()].
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # GDP as published at three quarterly snapshots
#'   gdp_panel <- fred_real_time_panel(
#'     "GDP",
#'     vintages = c("2023-04-30", "2023-07-31", "2023-10-31")
#'   )
#' })
#' options(op)
#' }
fred_real_time_panel <- function(series_id, vintages, from = NULL, to = NULL,
                                 units = "lin", frequency = NULL,
                                 aggregation = "avg", cache = TRUE) {
  series_id <- check_series_id(series_id)
  if (length(vintages) == 0L) {
    cli::cli_abort("{.arg vintages} must contain at least one date.")
  }
  vintages <- vapply(seq_along(vintages), function(i) {
    check_date(vintages[i], "vintages", call = parent.frame(3L))
  }, character(1L))
  vintages <- sort(unique(vintages))
  check_obs_args(units, aggregation, frequency)
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)

  long <- fred_each(series_id, function(sid) {
    fred_panel_one(sid, vintages, units = units, frequency = frequency,
                   aggregation = aggregation, from = from, to = to,
                   cache = cache)
  }, extra = c("vintage_date", "realtime_start", "realtime_end"))

  new_fred_tbl(long, query = list(
    series_id = series_id,
    units = units,
    frequency = frequency,
    aggregation = if (!is.null(frequency)) aggregation,
    from = from,
    to = to,
    vintage = paste(vintages, collapse = ",")
  ))
}


#' @noRd
check_no_frequency <- function(frequency, call = parent.frame()) {
  if (is.null(frequency)) return(invisible())
  cli::cli_abort(c(
    "{.arg frequency} cannot be used here: FRED changes the frequency of one vintage at a time.",
    "i" = "Use {.fn fred_real_time_panel} with {.arg frequency} for the vintages you need."
  ), call = call)
}


#' Every value one series has had, and when each stood
#'
#' @return A data frame with `date`, `series_id`, `value`, `realtime_start`
#'   and `realtime_end`, and the first day of FRED's archive as attribute
#'   `archive_start`. `NULL` if there are no observations.
#' @noRd
fred_history <- function(sid, units, from, to, cache) {
  key <- fred_cache_key(sid, units, "avg", NULL, from, to,
                        realtime_start = "first", realtime_end = "last")
  hit <- fred_cache_read(key, cache)
  if (!is.null(hit)) return(hit)

  vintages <- fred_vintages(sid)$vintage_date
  levels <- identical(units, "lin")
  size <- if (levels) fred_vintage_chunk$levels else fred_vintage_chunk$other
  first <- seq(1L, length(vintages), by = size)
  last <- c(first[-1L] - 1L, length(vintages))
  start <- vintages[first]
  end <- c(start[-1L] - 1, as.Date("9999-12-31"))

  parts <- lapply(seq_along(first), function(i) {
    obs <- fred_observations(
      sid, units = units, observation_start = from, observation_end = to,
      realtime_start = start[i], realtime_end = end[i],
      output_type = if (levels) 1L else 2L
    )
    if (length(obs) == 0L) return(NULL)
    if (levels) {
      field <- function(name) vapply(obs, `[[`, character(1L), name)
      data.frame(date = as.Date(field("date")), value = fred_number(field("value")),
                 realtime_start = as.Date(field("realtime_start")),
                 realtime_end = as.Date(field("realtime_end")))
    } else {
      .vintage_runs(.vintage_columns(obs), vintages[first[i]:last[i]], end[i])
    }
  })
  h <- do.call(rbind, parts)
  if (is.null(h)) {
    cli::cli_warn("FRED has no observations of {.val {sid}} for the dates asked for.")
    return(NULL)
  }
  h <- .join_runs(h, start[-1L])
  h <- data.frame(date = h$date, series_id = sid, value = h$value,
                  realtime_start = h$realtime_start,
                  realtime_end = h$realtime_end, stringsAsFactors = FALSE)
  attr(h, "archive_start") <- vintages[1L]
  fred_cache_write(h, key)
  h
}

# How many vintages to ask for at once. FRED allows 2,000 for levels. For
# other units it answers slowly, and past about 1,500 not at all.
fred_vintage_chunk <- list(levels = 2000L, other = 200L)


#' One series on each of several days
#' @noRd
fred_panel_one <- function(sid, vintages, units, frequency, aggregation,
                           from, to, cache) {
  key <- fred_cache_key(sid, units, aggregation, frequency, from, to,
                        vintage_dates = vintages)
  hit <- fred_cache_read(key, cache)
  if (!is.null(hit)) return(hit)

  if (is.null(frequency)) {
    first <- seq(1L, length(vintages), by = fred_vintage_chunk$other)
    parts <- lapply(first, function(i) {
      some <- vintages[i:min(i + fred_vintage_chunk$other - 1L, length(vintages))]
      obs <- fred_observations(
        sid, units = units, observation_start = from, observation_end = to,
        vintage_dates = paste(some, collapse = ","), output_type = 2L
      )
      if (length(obs)) .vintage_columns(obs)
    })
  } else {
    parts <- lapply(vintages, function(v) {
      one <- fred_obs_one(sid, units = units, aggregation = aggregation,
                          frequency = frequency, from = from, to = to,
                          realtime_start = v, realtime_end = v, cache = cache)
      if (!is.null(one)) {
        data.frame(date = one$date, vintage = as.Date(v), value = one$value)
      }
    })
  }
  p <- do.call(rbind, parts)
  none <- setdiff(vintages, format(unique(p$vintage)))
  if (length(none)) {
    cli::cli_warn("FRED has no observations of {.val {sid}} as of {.val {none}}.")
  }
  if (is.null(p)) return(NULL)

  p <- p[order(p$vintage, p$date), , drop = FALSE]
  out <- data.frame(date = p$date, series_id = sid, value = p$value,
                    vintage_date = p$vintage, realtime_start = p$vintage,
                    realtime_end = p$vintage, stringsAsFactors = FALSE)
  rownames(out) <- NULL
  if (!length(none)) fred_cache_write(out, key)
  out
}


#' Read observations that have a column for each vintage
#'
#' Each record holds a date and then values named `GDPC1_20220428`, or
#' `GDPC1_PCH_20220428` with `units = "pch"`. A vintage that did not have the
#' observation is left out.
#' @noRd
.vintage_columns <- function(obs) {
  dates <- as.Date(vapply(obs, `[[`, character(1L), "date"))
  cells <- lapply(obs, function(o) unlist(o[names(o) != "date"]))
  name <- as.character(unlist(lapply(cells, names)))
  cols <- unique(name)
  day <- as.Date(sub("^.*_", "", cols), format = "%Y%m%d")
  if (anyNA(day)) {
    cli::cli_abort("FRED sent vintages in a form this version of fred cannot read.",
                   class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
  data.frame(date = rep(dates, lengths(cells)),
             vintage = day[match(name, cols)],
             value = fred_number(as.character(unlist(cells, use.names = FALSE))))
}


#' Turn a value for each vintage into the days between which it stood
#'
#' @param cells From `.vintage_columns()`.
#' @param vintages Every vintage date the cells cover, in order.
#' @param end The last day the final vintage stood.
#' @noRd
.vintage_runs <- function(cells, vintages, end) {
  k <- match(cells$vintage, vintages)
  o <- order(cells$date, k)
  cells <- cells[o, , drop = FALSE]
  k <- k[o]
  n <- nrow(cells)
  if (n == 0L) return(NULL)
  prev <- seq_len(n - 1L)
  same <- cells$date[-1L] == cells$date[prev] & k[-1L] == k[prev] + 1L &
    .same_value(cells$value[-1L], cells$value[prev])
  from <- which(c(TRUE, !same))
  to <- c(from[-1L] - 1L, n)
  until <- c(vintages[-1L] - 1, end)
  data.frame(date = cells$date[from], value = cells$value[from],
             realtime_start = cells$vintage[from], realtime_end = until[k[to]])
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
