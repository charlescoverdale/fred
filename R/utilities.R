# Workflow utilities: event windows, frequency aggregation, interpolation.


#' Extract data windows around event dates
#'
#' Given a `fred_tbl` (or any data frame with a `date` column) and a vector of
#' event dates, returns one row per (event, observation) pair where the
#' observation falls inside the requested window. Useful for event studies
#' around FOMC decisions, recession peaks, or release dates.
#'
#' Long-format input with `series_id`/`value` is supported, as is wide-format
#' input from `fred_series(..., format = "wide")`. The window is in calendar
#' days; for monthly or quarterly data, choose a window large enough to
#' capture at least one observation.
#'
#' @param data A `fred_tbl` or `data.frame` with a `date` column.
#' @param events A character or Date vector of event dates.
#' @param window Integer length-2. Days before (negative or zero) and after
#'   (positive or zero) each event date. Default `c(-30L, 90L)`.
#'
#' @return A `fred_tbl` with the original columns plus `event_date` and
#'   `days_from_event`.
#'
#' @family utilities
#' @export
#' @examples
#' # Synthetic example, works offline
#' d <- seq(as.Date("2024-01-01"), as.Date("2024-12-31"), by = "month")
#' df <- data.frame(date = d, value = seq_along(d))
#' events <- as.Date(c("2024-03-15", "2024-09-15"))
#' fred_event_window(df, events = events, window = c(-30L, 60L))
#'
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Unemployment around the 2024 projection meetings (needs an API key)
#'   ur <- fred_series("UNRATE", from = "2023-01-01")
#'   sep <- fred_fomc_dates(year = 2024, sep_only = TRUE)
#'   fred_event_window(ur, events = sep$date, window = c(-60L, 60L))
#' })
#' options(op)
#' }
fred_event_window <- function(data, events, window = c(-30L, 90L)) {
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.")
  }
  if (!"date" %in% names(data)) {
    cli::cli_abort("{.arg data} must have a {.code date} column.")
  }
  if (length(events) == 0L) {
    cli::cli_abort("{.arg events} must contain at least one date.")
  }
  if (length(window) != 2L) {
    cli::cli_abort("{.arg window} must be a length-2 integer vector.")
  }
  events <- as_dates(events, "events")
  if (anyNA(events)) {
    cli::cli_abort("{.arg events} contains missing dates.")
  }
  if (!is.numeric(window) || anyNA(window)) {
    cli::cli_abort("{.arg window} must be a length-2 integer vector.")
  }
  window <- as.integer(window)
  if (window[1L] > window[2L]) {
    cli::cli_abort("{.arg window}: first element must be <= second element.")
  }

  date_col <- as_dates(data$date, "data$date")

  pieces <- lapply(events, function(ev) {
    in_win <- !is.na(date_col) &
              date_col >= (ev + window[1L]) &
              date_col <= (ev + window[2L])
    if (!any(in_win)) return(NULL)
    sub <- data[in_win, , drop = FALSE]
    sub$event_date <- ev
    sub$days_from_event <- as.integer(date_col[in_win] - ev)
    sub
  })

  pieces <- pieces[!vapply(pieces, is.null, logical(1L))]
  if (length(pieces) == 0L) {
    out <- data[0L, , drop = FALSE]
    out$event_date <- as.Date(character(0L))
    out$days_from_event <- integer(0L)
  } else {
    out <- do.call(rbind, pieces)
    rownames(out) <- NULL
  }

  q <- attr(data, "fred_query") %||% list()
  q$event_window <- list(window = window, n_events = length(events))
  new_fred_tbl(out, query = q)
}


#' Aggregate FRED observations to a coarser frequency
#'
#' Aggregates a long-format `fred_tbl` (with `date`, `series_id`, `value`) or
#' a wide-format `fred_tbl` (date plus one column per series) to a coarser
#' calendar frequency. For long format, aggregation is performed per
#' `series_id`; for wide format, per numeric column. A panel from
#' [fred_real_time_panel()] is aggregated within each vintage.
#'
#' Use this when you have, say, daily Treasury yields and need a monthly
#' average, or weekly initial claims aggregated to monthly totals. To have FRED
#' do it, pass `frequency = "m"` to [fred_series()] instead; for a daily series
#' the monthly average, sum and last value are the same up to FRED's rounding.
#'
#' Missing values are left out. A period with no values at all is `NA`,
#' whatever the function. A period for which the data have only just begun, or
#' stop part way, is aggregated from the values there are: check the first and
#' last rows. Each weekly value goes to the period its date falls in, and
#' weekly FRED series are dated by the day the week ends.
#'
#' @param data A `fred_tbl` or `data.frame` with a `date` column.
#' @param fun Character. Aggregation function. One of `"mean"`, `"sum"`,
#'   `"first"`, `"last"`, `"median"`, `"min"`, `"max"`. Default `"mean"`.
#'   `"first"` and `"last"` go by date, not by the order of the rows.
#' @param by Character. Target frequency. One of `"week"`, `"month"`,
#'   `"quarter"`, `"year"`. Default `"month"`.
#'
#' @return A `fred_tbl` with `date` set to the first day of each period (for
#'   weeks, the Monday), sorted by series and date. Long format keeps
#'   `series_id`, `value` and `vintage_date` if there is one; wide format keeps
#'   the numeric columns.
#'
#' @family utilities
#' @export
#' @examples
#' # Synthetic example: aggregate daily synthetic data to monthly means
#' d <- seq(as.Date("2024-01-01"), as.Date("2024-06-30"), by = "day")
#' daily <- data.frame(date = d, series_id = "X", value = rnorm(length(d)))
#' fred_aggregate(daily, fun = "mean", by = "month")
#'
#' # Wide-format input also works
#' wide <- data.frame(date = d, A = rnorm(length(d)), B = rnorm(length(d)))
#' fred_aggregate(wide, fun = "sum", by = "quarter")
#'
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Needs an API key
#'   daily_yields <- fred_series("DGS10", from = "2023-01-01")
#'   monthly_yields <- fred_aggregate(daily_yields, fun = "mean", by = "month")
#' })
#' options(op)
#' }
fred_aggregate <- function(data, fun = "mean", by = "month") {
  check_data(data)
  check_choice(fun, c("mean", "sum", "first", "last", "median", "min", "max"), "fun")
  check_choice(by, c("week", "month", "quarter", "year"), "by")

  pick <- switch(fun,
    mean = mean, sum = sum, median = stats::median, min = min, max = max,
    first = function(x) x[1L],
    last = function(x) x[length(x)]
  )
  one <- function(x) {
    x <- x[!is.na(x)]
    if (length(x)) as.numeric(pick(x)) else NA_real_
  }

  query <- attr(data, "fred_query") %||% list()
  data <- as.data.frame(data)
  data$date <- as_dates(data$date, "data$date")
  if (anyNA(data$date)) cli::cli_abort("{.arg data} has rows with no date.")
  data <- data[order(data$date), , drop = FALSE]

  long <- all(c("series_id", "value") %in% names(data))
  if (long) {
    if (!is.numeric(data$value)) {
      cli::cli_abort("{.code value} must be numeric.")
    }
    keys <- intersect(c("series_id", "vintage_date"), names(data))
    check_one_value(data[c("date", keys)])
    value_cols <- "value"
  } else {
    keys <- character(0L)
    if (anyDuplicated(data$date)) {
      cli::cli_abort("{.arg data} has more than one row for some dates.")
    }
    value_cols <- setdiff(names(data), "date")
    value_cols <- value_cols[vapply(data[value_cols], is.numeric, logical(1L))]
    if (length(value_cols) == 0L) {
      cli::cli_abort("{.arg data} has no numeric columns to aggregate.")
    }
  }

  data$date <- .period_floor(data$date, by)
  cols <- c("date", keys)
  group <- .group_id(data[cols])
  first <- !duplicated(group)
  out <- data[first, cols, drop = FALSE]
  for (col in value_cols) {
    out[[col]] <- unname(vapply(split(data[[col]], group), one, numeric(1L)))[group[first]]
  }
  out <- out[, c("date", intersect("series_id", keys), value_cols,
                 intersect("vintage_date", keys)), drop = FALSE]
  o <- do.call(order, c(unname(as.list(out[c(keys, "date")])), list(method = "radix")))
  out <- out[o, , drop = FALSE]
  rownames(out) <- NULL

  query$aggregation <- list(by = by, fun = fun)
  new_fred_tbl(out, query = query)
}


#' Fill missing values in a FRED series, or move it to a higher frequency
#'
#' Fills `NA` values in the `value` column (long format) or in numeric columns
#' (wide format). Two methods are supported: last-observation-carry-forward
#' (`"locf"`) and linear interpolation between adjacent observed values
#' (`"linear"`). With `by`, rows are first added for the periods in between, so
#' a quarterly series becomes a monthly one.
#'
#' Linear interpolation goes by date: a value a third of the way between two
#' observations gets a third of the change, however many rows lie between.
#'
#' Boundary behaviour: with `method = "locf"`, leading `NA`s remain `NA`
#' because there is no prior observation to carry forward. With
#' `method = "linear"`, neither leading nor trailing `NA`s are filled, because
#' that would be extrapolation.
#'
#' With `by`, rows run from the first to the last observation date of each
#' series, so quarterly data ending with the third quarter, dated 1 July, stop
#' at July. FRED dates a quarter by its first day; an average for the quarter
#' belongs in the middle of it, so monthly values made this way run about a
#' month early. Filled values are estimates, not data.
#'
#' @param data A `fred_tbl` or `data.frame` with a `date` column.
#' @param method Character. `"locf"` (default) carries the last observed
#'   value forward. `"linear"` does linear interpolation between adjacent
#'   non-`NA` values.
#' @param by Character. Optional higher frequency to add rows for: `"day"`,
#'   `"week"` (Mondays), `"month"` or `"quarter"`. `NULL` (the default) fills
#'   only the rows already there.
#'
#' @return A `fred_tbl` with interior `NA`s filled (see the boundary note
#'   above), sorted by series and date. In rows added by `by`, columns other
#'   than the date, the series, the vintage and the values are `NA`.
#'
#' @family utilities
#' @export
#' @examples
#' # Synthetic example: fill interior NAs
#' d <- seq(as.Date("2024-01-01"), by = "month", length.out = 6L)
#' df <- data.frame(date = d, series_id = "X",
#'                  value = c(NA, 2, NA, NA, 5, NA))
#' fred_interpolate(df, method = "locf")
#' fred_interpolate(df, method = "linear")
#'
#' # Quarterly to monthly
#' q <- data.frame(date = as.Date(c("2024-01-01", "2024-04-01")),
#'                 series_id = "Q", value = c(100, 109))
#' fred_interpolate(q, method = "linear", by = "month")
#'
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Needs an API key
#'   gdp <- fred_series("GDPC1", from = "2020-01-01")
#'   gdp_monthly <- fred_interpolate(gdp, method = "linear", by = "month")
#' })
#' options(op)
#' }
fred_interpolate <- function(data, method = c("locf", "linear"), by = NULL) {
  check_data(data)
  method <- match.arg(method)
  if (!is.null(by)) check_choice(by, c("day", "week", "month", "quarter"), "by")

  query <- attr(data, "fred_query") %||% list()
  data <- as.data.frame(data)
  data$date <- as_dates(data$date, "data$date")
  if (anyNA(data$date)) cli::cli_abort("{.arg data} has rows with no date.")

  if (all(c("series_id", "value") %in% names(data))) {
    keys <- intersect(c("series_id", "vintage_date"), names(data))
    check_one_value(data[c("date", keys)])
    value_cols <- "value"
  } else {
    keys <- character(0L)
    if (anyDuplicated(data$date)) {
      cli::cli_abort("{.arg data} has more than one row for some dates.")
    }
    value_cols <- setdiff(names(data), "date")
    value_cols <- value_cols[vapply(data[value_cols], is.numeric, logical(1L))]
  }

  fill <- function(x, day) {
    ok <- !is.na(x)
    if (sum(ok) < (if (method == "locf") 1L else 2L)) return(x)
    if (method == "linear") {
      stats::approx(day[ok], x[ok], xout = day, rule = 1)$y
    } else {
      last <- cumsum(ok)
      last[last == 0L] <- NA
      x[ok][last]
    }
  }

  group <- if (length(keys)) .group_id(data[keys]) else rep(1L, nrow(data))
  parts <- lapply(split(data, group), function(g) {
    if (!is.null(by)) g <- .add_dates(g, by, keys)
    g <- g[order(g$date), , drop = FALSE]
    g[value_cols] <- lapply(g[value_cols], fill, day = as.numeric(g$date))
    g
  })
  out <- if (length(parts)) do.call(rbind, unname(parts)) else data
  if (length(keys)) {
    o <- do.call(order, c(unname(as.list(out[c(keys, "date")])), list(method = "radix")))
    out <- out[o, , drop = FALSE]
  }
  rownames(out) <- NULL

  query$interpolation <- method
  if (!is.null(by)) query$interpolation_by <- by
  new_fred_tbl(out, query = query)
}


#' Add a row for the start of each period between the first and last date
#' @noRd
.add_dates <- function(g, by, keys) {
  start <- .period_floor(min(g$date), by)
  step <- if (by == "quarter") "3 months" else by
  grid <- seq(start, max(g$date), by = step)
  grid <- grid[grid >= min(g$date) & !grid %in% g$date]
  if (!length(grid)) return(g)
  more <- g[rep(NA_integer_, length(grid)), , drop = FALSE]
  more$date <- grid
  more[keys] <- lapply(g[keys], function(k) rep(k[1L], length(grid)))
  rbind(g, more)
}


#' A data frame with a date column
#' @noRd
check_data <- function(data, call = parent.frame()) {
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.", call = call)
  }
  if (!"date" %in% names(data)) {
    cli::cli_abort("{.arg data} must have a {.code date} column.", call = call)
  }
}


#' Stop if a series has more than one value for a date
#'
#' That is what [fred_all_vintages()] returns, and to average or interpolate
#' across vintages would mix old and new data without a word.
#' @noRd
check_one_value <- function(data, call = parent.frame()) {
  if (!anyDuplicated(data)) return(invisible())
  cli::cli_abort(c(
    "{.arg data} has more than one value of a series for the same date.",
    "i" = "If it holds every vintage, choose one first, or use {.fn fred_real_time_panel}, which labels each."
  ), call = call)
}


#' Number the distinct rows of a data frame, in order of appearance
#' @noRd
.group_id <- function(df) {
  codes <- lapply(unname(as.list(df)), function(col) match(col, unique(col)))
  key <- do.call(paste, codes)
  match(key, unique(key))
}


#' Floor a Date vector to the start of day, week (Monday), month, quarter, or
#' year.
#' @noRd
.period_floor <- function(d, by) {
  lt <- as.POSIXlt(d)
  first <- function(month) {
    as.Date(sprintf("%04d-%02d-01", as.integer(lt$year + 1900L), as.integer(month)))
  }
  switch(by,
    day     = d,
    week    = d - (lt$wday - 1L) %% 7L,
    month   = first(lt$mon + 1L),
    quarter = first((lt$mon %/% 3L) * 3L + 1L),
    year    = first(rep(1L, length(d)))
  )
}
