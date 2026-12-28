# Past versions of a series, from ALFRED, FRED's archive.
#
# FRED can send more than one version at a time in two forms, each with limits
# that shape the code here:
# - output_type 1 gives one row for each value and the days it stood for, but
#   only for levels, and for at most 2,000 versions at a time;
# - output_type 2 gives a column for each version, with any `units`.
# Neither can change the frequency.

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
#' returned as they stood on the archive's first day, with a warning that says
#' how many there are. Set `from` to leave them out.
#'
#' With `units` such as `"pca"`, each value is the growth rate as it was
#' reported on the day, from the figures of that day.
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
        "The first figure is not known for {n} observation{?s} of {.val {sid}}, up to {last}.",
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


#' Every value one series has had, and when each stood
#'
#' @return A data frame with `date`, `series_id`, `value`, `realtime_start`
#'   and `realtime_end`, and the first day of FRED's archive as attribute
#'   `archive_start`. `NULL` if there are no observations.
#' @noRd
fred_history <- function(sid, units, from, to, cache) {
  key <- fred_cache_key(sid, units, "avg", NULL, from, to, "first", "last")
  h <- fred_cached(key, cache, what = sprintf("the history of \"%s\"", sid), download = function() {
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
        data.frame(date = as.Date(fred_field(obs, "date")),
                   value = fred_number(fred_field(obs, "value")),
                   realtime_start = as.Date(fred_field(obs, "realtime_start")),
                   realtime_end = as.Date(fred_field(obs, "realtime_end")))
      } else {
        .vintage_runs(.vintage_columns(obs), vintages[first[i]:last[i]], end[i])
      }
    })
    h <- do.call(rbind, parts)
    if (is.null(h)) return(NULL)
    h <- .join_runs(h, start[-1L])
    h <- data.frame(date = h$date, series_id = sid, value = h$value,
                    realtime_start = h$realtime_start,
                    realtime_end = h$realtime_end, stringsAsFactors = FALSE)
    attr(h, "archive_start") <- vintages[1L]
    h
  })
  if (is.null(h)) warn_no_observations(sid)
  h
}

# How many versions to ask for at once. FRED allows 2,000 for levels. For
# other units it answers slowly, and past about 1,500 not at all.
fred_vintage_chunk <- list(levels = 2000L, other = 200L)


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
  # When the last day asked for is not a vintage, FRED adds a column for it that
  # repeats the vintage before
  cells <- cells[cells$vintage != end | cells$vintage %in% vintages, , drop = FALSE]
  k <- match(cells$vintage, vintages)
  if (anyNA(k)) {
    cli::cli_abort(c("FRED's archive changed while it was being read.", "i" = "Try again."),
                   class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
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
