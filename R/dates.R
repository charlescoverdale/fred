#' Dates of US recessions
#'
#' The start and end of every US recession since 1857, as dated by the National
#' Bureau of Economic Research (NBER). With `flag`, says for each of your own
#' dates whether it was in a recession. Needs no key and no internet.
#'
#' Source: [US Business Cycle Expansions and
#' Contractions](https://www.nber.org/research/data/us-business-cycle-expansions-and-contractions).
#' The table is part of the package, so a new recession needs a new version of
#' the package. The NBER announces a peak or a trough months after it happens,
#' so the latest dates may still change.
#'
#' The peak is the last month of the expansion. A recession therefore runs from
#' the day after the peak month ends to the end of the trough month. FRED's
#' series `USREC` (monthly) and `USRECD` (daily) use the same rule, and `flag`
#' gives the same answers. A quarterly date is judged by its first day.
#'
#' @param from,to Optional dates: keep recessions with a peak on or after `from`
#'   and a trough on or before `to`. A `Date` or a `"YYYY-MM-DD"` string.
#' @param flag Optional vector of dates to look up. Cannot be used with `from` or
#'   `to`.
#'
#' @return A data frame of class `fred_tbl`. Without `flag`, a row for each
#'   recession: `peak` and `trough` (months, given by their first day) and
#'   `duration_months`, counted from peak to trough as the NBER does. With
#'   `flag`, a row for each of your dates: `date` and `in_recession` (`TRUE` or
#'   `FALSE`). A missing date gives `NA`, and so does one before December 1854,
#'   where the NBER's dates begin, with a warning.
#'
#' @family dates
#' @export
#' @examples
#' fred_recession_dates(from = "1948-01-01")
#'
#' # Was the US in recession in each month of 2020?
#' fred_recession_dates(flag = seq(as.Date("2020-01-01"), by = "month",
#'                                 length.out = 12))
fred_recession_dates <- function(from = NULL, to = NULL, flag = NULL) {
  rec <- .fred_nber_recessions()

  if (!is.null(flag)) {
    if (!is.null(from) || !is.null(to)) {
      cli::cli_abort(c(
        "{.arg flag} cannot be used with {.arg from} or {.arg to}.",
        "i" = "They choose recessions from the table; {.arg flag} looks up your own dates."
      ))
    }
    flag <- as_dates(flag, "flag")
    # How many recessions had started, and how many had ended, by each day
    in_rec <- findInterval(flag, .next_month(rec$peak)) >
      findInterval(flag, .next_month(rec$trough))
    # The recession that ended in December 1854 is the first the NBER dates, and
    # the month it began is not known
    in_rec[which(flag >= as.Date("1854-12-01") & flag < as.Date("1855-01-01"))] <- TRUE
    early <- which(flag < as.Date("1854-12-01"))
    if (length(early)) {
      in_rec[early] <- NA
      cli::cli_warn("The NBER's dates begin in December 1854. {length(early)} date{?s} in {.arg flag} {?is/are} before that, and given as {.code NA}.")
    }
    out <- data.frame(date = flag, in_recession = in_rec, stringsAsFactors = FALSE)
    return(new_fred_tbl(out, query = list(endpoint = "recession_dates", flag = TRUE)))
  }

  from <- check_date(from, "from")
  to <- check_date(to, "to")
  check_range(from, to)
  if (!is.null(from)) rec <- rec[rec$peak >= as.Date(from), , drop = FALSE]
  if (!is.null(to)) rec <- rec[rec$trough <= as.Date(to), , drop = FALSE]
  rec$duration_months <- .month_count(rec$trough) - .month_count(rec$peak)
  rownames(rec) <- NULL
  new_fred_tbl(rec, query = list(endpoint = "recession_dates"))
}


#' The NBER's peaks and troughs
#'
#' From https://www.nber.org/research/data/us-business-cycle-expansions-and-contractions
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
