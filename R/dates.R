# Static reference dates: NBER recessions and FOMC meetings.
#
# These return curated reference data without an API call. Useful for event
# studies, recession shading on plots, and aligning macro analysis to known
# policy dates.


#' NBER US business-cycle reference dates
#'
#' Returns the NBER Business Cycle Dating Committee's reference dates for US
#' business-cycle peaks and troughs since 1857. With `flag = NULL` (default),
#' returns one row per recession (peak, trough, duration). Pass a vector of
#' observation dates as `flag` to get back a data frame indicating whether
#' each observation falls within a recession.
#'
#' Source: NBER Business Cycle Dating Committee
#' (\url{https://www.nber.org/research/data/us-business-cycle-expansions-and-contractions}).
#' `peak` and `trough` are months, given by their first day.
#' `duration_months` counts from peak to trough, as the NBER does: the
#' recession of 2020, with its peak in February and its trough in April, lasted
#' two months.
#'
#' The peak month is the last month of the expansion. So with `flag`, a
#' recession runs from the day after the peak month ends to the end of the
#' trough month. FRED's series `USREC` (monthly) and `USRECD` (daily) use the
#' same rule, and `flag` gives the same answers. A quarterly date is judged by
#' its first day, which differs from FRED's quarterly `USRECQ` in two quarters
#' since 1947: the third quarter of 1953 and the first of 2020.
#'
#' @param from Optional character or Date. Filter to recessions whose peak
#'   is on or after this date.
#' @param to Optional character or Date. Filter to recessions whose trough
#'   is on or before this date.
#' @param flag Optional vector of dates. If supplied, returns a data frame
#'   `data.frame(date, in_recession)` indicating whether each date falls
#'   within an NBER recession. Useful as a regression covariate or for
#'   plotting. The latest dates may change: the NBER announces a peak or
#'   trough months after it happens.
#'
#' @return A `fred_tbl`. Default columns: `peak`, `trough`, `duration_months`.
#'   With `flag`: `date`, `in_recession`.
#'
#' @family dates
#' @export
#' @examples
#' # All recessions since 1857
#' fred_recession_dates()
#'
#' # Modern era only
#' fred_recession_dates(from = "1948-01-01")
#'
#' # Flag a vector of dates
#' fred_recession_dates(flag = seq(as.Date("2007-01-01"), as.Date("2010-12-01"),
#'                                 by = "month"))
fred_recession_dates <- function(from = NULL, to = NULL, flag = NULL) {
  rec <- .fred_nber_recessions()

  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)
  if (!is.null(from)) rec <- rec[rec$peak >= as.Date(from), , drop = FALSE]
  if (!is.null(to)) rec <- rec[rec$trough <= as.Date(to), , drop = FALSE]

  if (!is.null(flag)) {
    flag <- as_dates(flag, "flag")
    # How many recessions had started, and how many had ended, by each day
    started <- findInterval(flag, .next_month(rec$peak))
    ended <- findInterval(flag, .next_month(rec$trough))
    in_rec <- started > ended
    out <- data.frame(date = flag, in_recession = in_rec,
                      stringsAsFactors = FALSE)
    return(new_fred_tbl(out, query = list(
      endpoint = "recession_dates", flag = TRUE, n = nrow(out)
    )))
  }

  rec$duration_months <- .month_count(rec$trough) - .month_count(rec$peak)
  rownames(rec) <- NULL
  new_fred_tbl(rec, query = list(
    endpoint = "recession_dates", n = nrow(rec)
  ))
}


#' FOMC scheduled meeting dates and decisions
#'
#' Returns the dates of FOMC decisions from 2017 to 2027: the last day of each
#' scheduled meeting, when the statement is released, and the two unscheduled
#' rate cuts of 3 and 15 March 2020. Each row also has the meeting type and a
#' flag for whether a Summary of Economic Projections (SEP) was, or is due to
#' be, released. Useful as a left table for event-study windows around
#' monetary-policy decisions.
#'
#' Source: the Federal Reserve Board's calendars
#' (\url{https://www.federalreserve.gov/monetarypolicy/fomccalendars.htm}),
#' read on 26 December 2026. The table is part of the package and does not
#' update itself. The Fed calls dates in the future tentative. Notation votes
#' and other unscheduled meetings are left out, as is the scheduled meeting of
#' 17 and 18 March 2020, which was cancelled.
#'
#' @param from Optional character or Date. Filter to meetings on or after
#'   this date.
#' @param to Optional character or Date. Filter to meetings on or before
#'   this date.
#' @param year Optional integer vector. Filter to specific calendar years. A
#'   year the table does not cover gives a warning.
#' @param sep_only Logical. If `TRUE`, return only meetings that released
#'   an SEP (typically four per year). Default `FALSE`.
#'
#' @return A `fred_tbl` with columns `date`, `type`, `sep`.
#'
#' @family dates
#' @export
#' @examples
#' # All meetings since 2017
#' fred_fomc_dates()
#'
#' # 2022 hiking cycle
#' fred_fomc_dates(year = 2022)
#'
#' # Meetings with projections only
#' fred_fomc_dates(year = 2024, sep_only = TRUE)
fred_fomc_dates <- function(from = NULL, to = NULL, year = NULL,
                            sep_only = FALSE) {
  meetings <- .fred_fomc_meetings()
  yr <- as.integer(format(meetings$date, "%Y"))
  covered <- range(yr)

  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)
  if (!is.null(year) && (!is.numeric(year) || anyNA(year) || any(year != round(year)))) {
    cli::cli_abort("{.arg year} must be a vector of whole years, such as {.code 2024:2026}.")
  }
  asked <- c(year, as.integer(substr(c(from, to), 1L, 4L)))
  outside <- sort(unique(asked[asked < covered[1L] | asked > covered[2L]]))
  if (length(outside)) {
    cli::cli_warn(c(
      "The table of FOMC meetings covers {covered[1L]} to {covered[2L]}, not {outside}.",
      "i" = "Later meetings are at {.url https://www.federalreserve.gov/monetarypolicy/fomccalendars.htm}."
    ))
  }

  keep <- rep(TRUE, nrow(meetings))
  if (!is.null(from)) keep <- keep & meetings$date >= as.Date(from)
  if (!is.null(to)) keep <- keep & meetings$date <= as.Date(to)
  if (!is.null(year)) keep <- keep & yr %in% year
  meetings <- meetings[keep, , drop = FALSE]
  if (isTRUE(sep_only)) {
    meetings <- meetings[meetings$sep, , drop = FALSE]
  }

  rownames(meetings) <- NULL
  new_fred_tbl(meetings, query = list(
    endpoint = "fomc_dates", n = nrow(meetings)
  ))
}


#' NBER recession reference data
#'
#' US business-cycle peaks and troughs since 1857. Source: NBER Business
#' Cycle Dating Committee.
#' @noRd
.fred_nber_recessions <- function() {
  data.frame(
    peak = as.Date(c(
      "1857-06-01","1860-10-01","1865-04-01","1869-06-01","1873-10-01",
      "1882-03-01","1887-03-01","1890-07-01","1893-01-01","1895-12-01",
      "1899-06-01","1902-09-01","1907-05-01","1910-01-01","1913-01-01",
      "1918-08-01","1920-01-01","1923-05-01","1926-10-01","1929-08-01",
      "1937-05-01","1945-02-01","1948-11-01","1953-07-01","1957-08-01",
      "1960-04-01","1969-12-01","1973-11-01","1980-01-01","1981-07-01",
      "1990-07-01","2001-03-01","2007-12-01","2020-02-01"
    )),
    trough = as.Date(c(
      "1858-12-01","1861-06-01","1867-12-01","1870-12-01","1879-03-01",
      "1885-05-01","1888-04-01","1891-05-01","1894-06-01","1897-06-01",
      "1900-12-01","1904-08-01","1908-06-01","1912-01-01","1914-12-01",
      "1919-03-01","1921-07-01","1924-07-01","1927-11-01","1933-03-01",
      "1938-06-01","1945-10-01","1949-10-01","1954-05-01","1958-04-01",
      "1961-02-01","1970-11-01","1975-03-01","1980-07-01","1982-11-01",
      "1991-03-01","2001-11-01","2009-06-01","2020-04-01"
    )),
    stringsAsFactors = FALSE
  )
}


#' FOMC scheduled meeting reference data
#'
#' Decision dates for FOMC scheduled meetings, plus selected unscheduled
#' interventions during stress periods. `sep` flags meetings that released
#' a Summary of Economic Projections.
#' @noRd
.fred_fomc_meetings <- function() {
  raw <- list(
    # 2017
    list("2017-02-01", "regular", FALSE), list("2017-03-15", "regular", TRUE),
    list("2017-05-03", "regular", FALSE), list("2017-06-14", "regular", TRUE),
    list("2017-07-26", "regular", FALSE), list("2017-09-20", "regular", TRUE),
    list("2017-11-01", "regular", FALSE), list("2017-12-13", "regular", TRUE),
    # 2018
    list("2018-01-31", "regular", FALSE), list("2018-03-21", "regular", TRUE),
    list("2018-05-02", "regular", FALSE), list("2018-06-13", "regular", TRUE),
    list("2018-08-01", "regular", FALSE), list("2018-09-26", "regular", TRUE),
    list("2018-11-08", "regular", FALSE), list("2018-12-19", "regular", TRUE),
    # 2019
    list("2019-01-30", "regular", FALSE), list("2019-03-20", "regular", TRUE),
    list("2019-05-01", "regular", FALSE), list("2019-06-19", "regular", TRUE),
    list("2019-07-31", "regular", FALSE), list("2019-09-18", "regular", TRUE),
    list("2019-10-30", "regular", FALSE), list("2019-12-11", "regular", TRUE),
    # 2020
    list("2020-01-29", "regular", FALSE),
    list("2020-03-03", "unscheduled", FALSE),
    list("2020-03-15", "unscheduled", FALSE),
    list("2020-04-29", "regular", FALSE), list("2020-06-10", "regular", TRUE),
    list("2020-07-29", "regular", FALSE), list("2020-09-16", "regular", TRUE),
    list("2020-11-05", "regular", FALSE), list("2020-12-16", "regular", TRUE),
    # 2021
    list("2021-01-27", "regular", FALSE), list("2021-03-17", "regular", TRUE),
    list("2021-04-28", "regular", FALSE), list("2021-06-16", "regular", TRUE),
    list("2021-07-28", "regular", FALSE), list("2021-09-22", "regular", TRUE),
    list("2021-11-03", "regular", FALSE), list("2021-12-15", "regular", TRUE),
    # 2022
    list("2022-01-26", "regular", FALSE), list("2022-03-16", "regular", TRUE),
    list("2022-05-04", "regular", FALSE), list("2022-06-15", "regular", TRUE),
    list("2022-07-27", "regular", FALSE), list("2022-09-21", "regular", TRUE),
    list("2022-11-02", "regular", FALSE), list("2022-12-14", "regular", TRUE),
    # 2023
    list("2023-02-01", "regular", FALSE), list("2023-03-22", "regular", TRUE),
    list("2023-05-03", "regular", FALSE), list("2023-06-14", "regular", TRUE),
    list("2023-07-26", "regular", FALSE), list("2023-09-20", "regular", TRUE),
    list("2023-11-01", "regular", FALSE), list("2023-12-13", "regular", TRUE),
    # 2024
    list("2024-01-31", "regular", FALSE), list("2024-03-20", "regular", TRUE),
    list("2024-05-01", "regular", FALSE), list("2024-06-12", "regular", TRUE),
    list("2024-07-31", "regular", FALSE), list("2024-09-18", "regular", TRUE),
    list("2024-11-07", "regular", FALSE), list("2024-12-18", "regular", TRUE),
    # 2025
    list("2025-01-29", "regular", FALSE), list("2025-03-19", "regular", TRUE),
    list("2025-05-07", "regular", FALSE), list("2025-06-18", "regular", TRUE),
    list("2025-07-30", "regular", FALSE), list("2025-09-17", "regular", TRUE),
    list("2025-10-29", "regular", FALSE), list("2025-12-10", "regular", TRUE),
    # 2026
    list("2026-01-28", "regular", FALSE), list("2026-03-18", "regular", TRUE),
    list("2026-04-29", "regular", FALSE), list("2026-06-17", "regular", TRUE),
    list("2026-07-29", "regular", FALSE), list("2026-09-16", "regular", TRUE),
    list("2026-10-28", "regular", FALSE), list("2026-12-09", "regular", TRUE),
    # 2027
    list("2027-01-27", "regular", FALSE), list("2027-03-17", "regular", TRUE),
    list("2027-04-28", "regular", FALSE), list("2027-06-09", "regular", TRUE),
    list("2027-07-28", "regular", FALSE), list("2027-09-15", "regular", TRUE),
    list("2027-10-27", "regular", FALSE), list("2027-11-17", "regular", TRUE)
  )

  data.frame(
    date = as.Date(vapply(raw, `[[`, character(1L), 1L)),
    type = vapply(raw, `[[`, character(1L), 2L),
    sep  = vapply(raw, `[[`, logical(1L), 3L),
    stringsAsFactors = FALSE
  )
}


#' Months since year 0
#' @noRd
.month_count <- function(d) {
  lt <- as.POSIXlt(d)
  as.integer((lt$year + 1900L) * 12L + lt$mon)
}


#' The first day of the month after each date
#' @noRd
.next_month <- function(d) {
  m <- .month_count(d) + 1L
  as.Date(sprintf("%04d-%02d-01", m %/% 12L, m %% 12L + 1L))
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
  if (all(is.na(x))) return(as.Date(rep(NA_character_, length(x))))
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
