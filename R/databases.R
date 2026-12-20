# FRED-MD and FRED-QD: McCracken and Ng's monthly and quarterly databases
# for macroeconomic research. The St. Louis Fed publishes them as CSV files
# on its research website, not through the FRED API, so no API key is used.

fred_db_page <- "https://www.stlouisfed.org/research/economists/mccracken/fred-databases"
fred_db_host <- "https://www.stlouisfed.org"

#' FRED-MD monthly database for macroeconomic research
#'
#' Download FRED-MD, the monthly panel of about 125 US macroeconomic series
#' maintained by Michael McCracken at the Federal Reserve Bank of St. Louis.
#' It is the standard dataset for factor models, diffusion-index forecasting
#' and machine-learning forecasts of US macro aggregates. No API key is
#' needed: the files come from the St. Louis Fed website, not the FRED API.
#' [fred_qd()] gives the quarterly companion, FRED-QD.
#'
#' Each monthly vintage is the database as it stood when it was published,
#' so a pseudo-real-time forecast can use only the data available on each
#' date. FRED-MD vintages go back to August 1999. Vintages from past years
#' are held in zip archives of 20 to 50 MB; the first request for one
#' downloads its archive once and keeps it in the cache.
#'
#' With `transform = TRUE`, each series is made stationary using the code
#' the database assigns to it:
#' \tabular{ll}{
#'   1 \tab level, \eqn{x_t} \cr
#'   2 \tab first difference, \eqn{x_t - x_{t-1}} \cr
#'   3 \tab second difference \cr
#'   4 \tab natural log, \eqn{\log x_t} \cr
#'   5 \tab first difference of logs \cr
#'   6 \tab second difference of logs \cr
#'   7 \tab first difference of the percent change,
#'     \eqn{x_t / x_{t-1} - x_{t-1} / x_{t-2}} \cr
#' }
#' This follows the authors' MATLAB code (`prepare_missing.m`): a series
#' coded 4, 5 or 6 that is ever zero or negative is returned as all `NA`,
#' and the first two dates are dropped. Outliers are not removed.
#'
#' @param vintage The vintage to download: a `"YYYY-MM"` string or a `Date`
#'   (only its year and month are used). `NULL`, the default, downloads the
#'   latest vintage.
#' @param transform Logical. If `TRUE`, apply each series' transformation
#'   code (see Details). Default `FALSE` returns the series as published.
#' @param format Character. `"wide"` (the default) returns one row per date
#'   with one column per series. `"long"` returns one row per
#'   `(date, series_id)`.
#' @param cache Logical. If `TRUE` (the default), a vintage once downloaded
#'   is kept and reused, and the list of available vintages is refreshed
#'   after 24 hours (see `options(fred.cache_ttl = )`). Set to `FALSE` to
#'   download everything again.
#'
#' @return A `fred_tbl`. In wide format, columns are `date` plus one numeric
#'   column per series, named as in the source file. In long format, columns
#'   are `date`, `series_id` and `value`. The transformation codes are in
#'   `attr(x, "fred_query")$tcode`, a named integer vector.
#'
#' @references
#' McCracken, M. W. and Ng, S. (2016). FRED-MD: A Monthly Database for
#' Macroeconomic Research. *Journal of Business & Economic Statistics*,
#' 34(4), 574-589. \doi{10.1080/07350015.2015.1086655}
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Latest vintage, as published
#'   md <- fred_md()
#'
#'   # Stationary panel, ready for a factor model
#'   x <- fred_md(transform = TRUE)
#'
#'   # Transformation codes
#'   head(attr(md, "fred_query")$tcode)
#' })
#' options(op)
#' }
fred_md <- function(vintage = NULL, transform = FALSE,
                    format = c("wide", "long"), cache = TRUE) {
  format <- match.arg(format)
  fred_db(db = "md", vintage = vintage, transform = transform,
          format = format, cache = cache)
}


#' FRED-QD quarterly database for macroeconomic research
#'
#' Download FRED-QD, the quarterly companion to [fred_md()]: about 245 US
#' macroeconomic series, with vintages back to May 2018. It works as
#' [fred_md()] does, including vintages, transformation codes and caching,
#' and needs no API key.
#'
#' FRED-QD dates a quarter by its last month (`3/1/1959` is 1959 Q1). The
#' result dates it by its first day (`1959-01-01`), as [fred_series()] does,
#' so the two join directly.
#'
#' @inheritParams fred_md
#'
#' @return A `fred_tbl`, as for [fred_md()]. The transformation codes are in
#'   `attr(x, "fred_query")$tcode`, and `attr(x, "fred_query")$factors` flags
#'   the series McCracken and Ng use to estimate factors.
#'
#' @references
#' McCracken, M. W. and Ng, S. (2020). FRED-QD: A Quarterly Database for
#' Macroeconomic Research. NBER Working Paper 26872. \doi{10.3386/w26872}
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Latest vintage, long format
#'   qd <- fred_qd(format = "long")
#'
#'   # Stationary panel
#'   x <- fred_qd(transform = TRUE)
#' })
#' options(op)
#' }
fred_qd <- function(vintage = NULL, transform = FALSE,
                    format = c("wide", "long"), cache = TRUE) {
  format <- match.arg(format)
  fred_db(db = "qd", vintage = vintage, transform = transform,
          format = format, cache = cache)
}


#' Shared worker for fred_md() and fred_qd()
#' @noRd
fred_db <- function(db, vintage, transform, format, cache) {
  if (!is.logical(transform) || length(transform) != 1L || is.na(transform)) {
    cli::cli_abort("{.arg transform} must be {.code TRUE} or {.code FALSE}.")
  }
  vintage <- .fred_db_vintage(vintage)

  src <- .fred_db_locate(db, vintage, cache)
  parsed <- .fred_db_load(db, src, cache)

  values <- parsed$values
  dates <- parsed$date
  if (transform) {
    values <- .fred_db_transform(values, parsed$tcode)
    keep <- seq_along(dates) > 2L
    values <- values[keep, , drop = FALSE]
    dates <- dates[keep]
  }

  ids <- colnames(values)
  if (format == "wide") {
    out <- data.frame(date = dates, stringsAsFactors = FALSE)
    out <- cbind(out, as.data.frame(values, stringsAsFactors = FALSE,
                                    optional = TRUE))
    names(out) <- c("date", ids)
  } else {
    out <- data.frame(
      date = rep(dates, times = length(ids)),
      series_id = rep(ids, each = length(dates)),
      value = as.vector(values),
      stringsAsFactors = FALSE
    )
  }
  rownames(out) <- NULL

  new_fred_tbl(out, query = list(
    dataset = if (db == "md") "FRED-MD" else "FRED-QD",
    vintage = src$vintage,
    transform = if (transform) "tcode" else NULL,
    format = format,
    tcode = parsed$tcode,
    factors = parsed$factors,
    source = src$url
  ))
}


#' Validate a vintage argument and return it as "YYYY-MM"
#' @noRd
.fred_db_vintage <- function(vintage) {
  if (is.null(vintage)) return(NULL)
  bad <- function() {
    cli::cli_abort(c(
      "{.arg vintage} must be a single {.val YYYY-MM} string or a {.cls Date}.",
      "i" = "For example {.code vintage = \"2020-04\"}."
    ))
  }
  if (length(vintage) != 1L || is.na(vintage)) bad()
  if (inherits(vintage, "Date")) return(format(vintage, "%Y-%m"))
  if (!is.character(vintage)) bad()
  if (!grepl("^[0-9]{4}-[0-9]{2}(-[0-9]{2})?$", vintage)) bad()
  ym <- substr(vintage, 1L, 7L)
  if (is.na(as.Date(paste0(ym, "-01"), format = "%Y-%m-%d"))) bad()
  ym
}


#' The month before a "YYYY-MM" string
#' @noRd
.fred_db_prev_month <- function(ym) {
  format(as.Date(paste0(ym, "-01")) - 1L, "%Y-%m")
}


#' Download a file from the St. Louis Fed website and return its bytes
#'
#' The site stalls requests that carry a browser-like user agent without a
#' matching browser fingerprint, so keep the package's own user agent.
#' @noRd
.fred_db_fetch <- function(url) {
  req <- httr2::request(url)
  req <- httr2::req_user_agent(req, fred_user_agent)
  req <- httr2::req_retry(
    req,
    max_tries = 3L,
    is_transient = function(resp) httr2::resp_status(resp) %in% c(429L, 503L),
    backoff = ~ 5
  )
  req <- httr2::req_options(
    req,
    connecttimeout = 20L,
    low_speed_limit = 1L,
    low_speed_time = 60L
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  resp <- tryCatch(
    httr2::req_perform(req),
    error = function(e) {
      cli::cli_abort(c(
        "Failed to reach the St. Louis Fed website.",
        "i" = "Check your internet connection or try again later.",
        "i" = "Original error: {conditionMessage(e)}"
      ))
    }
  )
  status <- httr2::resp_status(resp)
  if (status >= 400L) {
    cli::cli_abort(c(
      "The St. Louis Fed website returned HTTP {status}.",
      "i" = "URL: {.url {url}}"
    ))
  }
  httr2::resp_body_raw(resp)
}


#' List the FRED-MD and FRED-QD files offered on the St. Louis Fed page
#'
#' Cached for `fred_cache_ttl()` hours, since a new vintage appears each
#' month.
#' @noRd
.fred_db_index <- function(cache = TRUE) {
  cache_dir <- fred_cache_dir()
  cache_file <- file.path(cache_dir, "fred_db_index.rds")
  if (isTRUE(cache) && file.exists(cache_file)) {
    age <- difftime(Sys.time(), file.info(cache_file)$mtime, units = "hours")
    if (as.numeric(age) < fred_cache_ttl()) return(readRDS(cache_file))
  }

  page <- rawToChar(.fred_db_fetch(fred_db_page))
  idx <- .fred_db_parse_index(page)
  if (nrow(idx) == 0L) {
    cli::cli_abort(c(
      "Found no FRED-MD or FRED-QD files on the St. Louis Fed page.",
      "i" = "The page may have changed: {.url {fred_db_page}}",
      "i" = "Please report this at {.url https://github.com/charlescoverdale/fred/issues}."
    ))
  }
  if (isTRUE(cache)) {
    dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
    saveRDS(idx, cache_file)
  }
  idx
}


#' Parse the file links on the FRED-MD page into an index
#'
#' Two kinds of file: one CSV per recent vintage (`monthly/2026-03-md.csv`,
#' or `monthly/2026-rev-08-md.csv` when a vintage was reissued), and zip
#' archives of past vintages, named for the range they hold except the
#' oldest FRED-MD archive (`historical_fred-md.zip`, 1999-08 to 2014-12).
#' @noRd
.fred_db_parse_index <- function(page) {
  hrefs <- regmatches(page, gregexpr('href="[^"]+"', page))[[1L]]
  hrefs <- gsub('^href="|"$', "", hrefs)
  hrefs <- unique(gsub("&amp;", "&", hrefs, fixed = TRUE))
  hrefs <- hrefs[grepl("/research/fred-md/", hrefs, fixed = TRUE)]
  urls <- ifelse(grepl("^https?://", hrefs), hrefs, paste0(fred_db_host, hrefs))
  paths <- sub("[?#].*$", "", hrefs)

  empty <- data.frame(db = character(0L), kind = character(0L),
                      first = character(0L), last = character(0L),
                      rev = logical(0L), url = character(0L),
                      stringsAsFactors = FALSE)

  csv_re <- "/(monthly|quarterly)/([0-9]{4})-(rev-)?([0-9]{2})-(md|qd)\\.csv$"
  is_csv <- grepl(csv_re, paths, ignore.case = TRUE)
  csv <- empty
  if (any(is_csv)) {
    m <- regmatches(paths[is_csv], regexec(csv_re, paths[is_csv], ignore.case = TRUE))
    m <- do.call(rbind, m)
    ym <- paste0(m[, 3L], "-", m[, 5L])
    csv <- data.frame(db = tolower(m[, 6L]), kind = "csv", first = ym,
                      last = ym, rev = nzchar(m[, 4L]), url = urls[is_csv],
                      stringsAsFactors = FALSE)
  }

  zip_re <- "historical[^/]*fred-(md|qd)[^/]*\\.zip$"
  is_zip <- grepl(zip_re, paths, ignore.case = TRUE)
  zip <- empty
  if (any(is_zip)) {
    zpaths <- paths[is_zip]
    db <- tolower(sub(paste0("^.*", zip_re), "\\1", zpaths, ignore.case = TRUE))
    range_re <- "([0-9]{4})-([0-9]{2})-to-([0-9]{4})-([0-9]{2})"
    has_range <- grepl(range_re, zpaths)
    r <- regmatches(zpaths, regexec(range_re, zpaths))
    first <- vapply(r, function(x) if (length(x)) paste0(x[2L], "-", x[3L]) else NA_character_, character(1L))
    last <- vapply(r, function(x) if (length(x)) paste0(x[4L], "-", x[5L]) else NA_character_, character(1L))
    zip <- data.frame(db = db, kind = "zip", first = first, last = last,
                      rev = FALSE, url = urls[is_zip],
                      stringsAsFactors = FALSE)
    # An archive without a range in its name holds everything before the
    # earliest ranged archive for the same database.
    for (i in which(!has_range)) {
      ranged <- zip$first[has_range & zip$db == zip$db[i]]
      if (length(ranged)) {
        zip$last[i] <- .fred_db_prev_month(min(ranged))
        zip$first[i] <- c(md = "1999-08", qd = "2018-05")[[zip$db[i]]]
      }
    }
    zip <- zip[!is.na(zip$first) & !is.na(zip$last), , drop = FALSE]
  }

  out <- rbind(csv, zip)
  out <- out[order(out$db, out$kind, out$first, out$rev), , drop = FALSE]
  rownames(out) <- NULL
  out
}


#' Work out which file holds the requested vintage
#' @noRd
.fred_db_locate <- function(db, vintage, cache) {
  idx <- .fred_db_index(cache)
  idx <- idx[idx$db == db, , drop = FALSE]
  label <- if (db == "md") "FRED-MD" else "FRED-QD"
  if (nrow(idx) == 0L) {
    cli::cli_abort("Found no {label} files on the St. Louis Fed page.")
  }

  if (is.null(vintage)) vintage <- max(idx$last)

  # A reissued ("rev") file sorts after the original, so the last match wins.
  csv <- idx[idx$kind == "csv" & idx$first == vintage, , drop = FALSE]
  if (nrow(csv)) {
    hit <- csv[nrow(csv), ]
    return(list(vintage = vintage, url = hit$url, rev = hit$rev, zip = FALSE))
  }
  zip <- idx[idx$kind == "zip" & idx$first <= vintage & idx$last >= vintage, ,
             drop = FALSE]
  if (nrow(zip)) {
    return(list(vintage = vintage, url = zip$url[1L], rev = FALSE, zip = TRUE))
  }
  cli::cli_abort(c(
    "No {label} vintage for {.val {vintage}}.",
    "i" = "Available vintages run from {min(idx$first)} to {max(idx$last)}."
  ))
}


#' Read a vintage, from the cache or the website, and parse it
#' @noRd
.fred_db_load <- function(db, src, cache) {
  cache_dir <- fred_cache_dir()
  cache_file <- file.path(cache_dir, sprintf(
    "fred_%s_%s%s.rds", db, src$vintage, if (isTRUE(src$rev)) "_rev" else ""
  ))
  if (isTRUE(cache) && file.exists(cache_file)) return(readRDS(cache_file))

  if (isTRUE(src$zip)) {
    lines <- .fred_db_from_zip(src, cache)
  } else {
    lines <- .fred_db_lines(rawToChar(.fred_db_fetch(src$url)))
  }
  parsed <- .fred_db_parse(lines, db)

  if (isTRUE(cache)) {
    dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
    saveRDS(parsed, cache_file)
  }
  parsed
}


#' Split file text into lines
#' @noRd
.fred_db_lines <- function(text) {
  strsplit(text, "\r?\n")[[1L]]
}


#' Extract one vintage from a historical zip archive
#'
#' Member names vary between archives: `2015-01.csv`, `FRED-MD_2025m12.csv`,
#' `FRED-MD-2025m08.csv`, `FRED-QD_2018m05.csv`, sometimes inside a folder.
#' @noRd
.fred_db_from_zip <- function(src, cache) {
  name <- basename(sub("[?#].*$", "", src$url))
  zipfile <- if (isTRUE(cache)) {
    file.path(fred_cache_dir(), name)
  } else {
    file.path(tempdir(), name)
  }

  if (!isTRUE(cache) || !file.exists(zipfile)) {
    cli::cli_inform(c(
      "i" = "Downloading the vintage archive {.file {name}} (20 to 50 MB).",
      " " = if (isTRUE(cache)) "It is kept in the cache, so this happens once."
    ))
    body <- .fred_db_fetch(src$url)
    dir.create(dirname(zipfile), recursive = TRUE, showWarnings = FALSE)
    # Write to a temporary name first so an interrupted download never
    # leaves a broken archive in the cache.
    partial <- paste0(zipfile, ".part")
    writeBin(body, partial)
    file.rename(partial, zipfile)
  }

  members <- utils::unzip(zipfile, list = TRUE)$Name
  yyyy <- substr(src$vintage, 1L, 4L)
  mm <- substr(src$vintage, 6L, 7L)
  pattern <- sprintf("(^|[^0-9])%s[-m]%s\\.csv$", yyyy, mm)
  hit <- grep(pattern, members, value = TRUE)
  if (length(hit) == 0L) {
    cli::cli_abort("Vintage {.val {src$vintage}} is not in the archive {.file {name}}.")
  }

  exdir <- tempfile("fred_db_")
  on.exit(unlink(exdir, recursive = TRUE), add = TRUE)
  utils::unzip(zipfile, files = hit[1L], exdir = exdir, junkpaths = TRUE)
  readLines(file.path(exdir, basename(hit[1L])), warn = FALSE)
}


#' Parse the lines of a FRED-MD or FRED-QD file
#'
#' Layout: a header row (`sasdate`, then series names); a `Transform:` row
#' of transformation codes (FRED-QD adds a `factors` row before it); then
#' one row per date (`1/1/1959`). Older files pad numbers with spaces and
#' some end in rows of bare commas.
#'
#' @return A list with `date`, `values` (numeric matrix), `tcode` and
#'   `factors` (named integer vectors; `factors` is `NULL` for FRED-MD).
#' @noRd
.fred_db_parse <- function(lines, db) {
  lines <- lines[nzchar(gsub("[,[:space:]]", "", lines))]
  if (length(lines) < 3L) {
    cli::cli_abort("The {toupper(db)} file is empty or malformed.")
  }
  fields <- lapply(strsplit(lines, ",", fixed = TRUE), trimws)
  header <- fields[[1L]]
  n <- length(header)
  rows <- do.call(rbind, lapply(fields[-1L], function(f) {
    length(f) <- n
    f
  }))

  label <- rows[, 1L]
  dates <- .fred_db_dates(label)
  cols <- which(!is.na(header) & nzchar(header))
  cols <- cols[cols != 1L]
  ids <- header[cols]

  code_row <- function(pattern) {
    i <- grep(pattern, label, ignore.case = TRUE)
    if (length(i) == 0L) return(NULL)
    stats::setNames(suppressWarnings(as.integer(rows[i[1L], cols])), ids)
  }
  tcode <- code_row("^transform")
  if (is.null(tcode)) {
    cli::cli_abort("The {toupper(db)} file has no row of transformation codes.")
  }
  factors <- code_row("^factors")

  obs <- !is.na(dates)
  vals <- rows[obs, cols, drop = FALSE]
  values <- matrix(suppressWarnings(as.numeric(vals)), nrow = nrow(vals),
                   dimnames = list(NULL, ids))
  d <- dates[obs]
  if (db == "qd") {
    # FRED-QD dates a quarter by its last month (3/1/1959 is 1959 Q1);
    # FRED dates it by its first day.
    lt <- as.POSIXlt(d)
    lt$mon <- (lt$mon %/% 3L) * 3L
    lt$mday <- 1L
    d <- as.Date(lt)
  }

  list(date = d, values = values, tcode = tcode, factors = factors)
}


#' Parse the date column: "1/1/1959" or "01/01/1959", else NA
#' @noRd
.fred_db_dates <- function(x) {
  d <- as.Date(x, format = "%m/%d/%Y")
  iso <- is.na(d)
  d[iso] <- as.Date(x[iso], format = "%Y-%m-%d")
  d
}


#' Apply transformation codes to every column of a matrix
#' @noRd
.fred_db_transform <- function(values, tcode) {
  bad <- names(tcode)[is.na(tcode) | !tcode %in% 1:7]
  if (length(bad)) {
    cli::cli_warn(c(
      "No valid transformation code for {length(bad)} series; returned as {.val NA}.",
      "i" = "{.val {bad}}"
    ))
  }
  for (j in seq_len(ncol(values))) {
    values[, j] <- .fred_tcode(values[, j], tcode[[j]])
  }
  values
}


#' Transform one series by its code, as in McCracken and Ng's
#' prepare_missing.m
#' @noRd
.fred_tcode <- function(x, code) {
  n <- length(x)
  na <- rep(NA_real_, n)
  if (is.na(code)) return(na)
  small <- 1e-6
  lag1 <- function(v) c(NA_real_, v[-length(v)])
  d1 <- function(v) v - lag1(v)
  xmin <- if (all(is.na(x))) NA_real_ else min(x, na.rm = TRUE)
  switch(
    as.character(code),
    "1" = x,
    "2" = d1(x),
    "3" = d1(d1(x)),
    "4" = if (!is.na(xmin) && xmin >= small) log(x) else na,
    "5" = if (!is.na(xmin) && xmin > small) d1(log(x)) else na,
    "6" = if (!is.na(xmin) && xmin > small) d1(d1(log(x))) else na,
    "7" = d1(x / lag1(x) - 1),
    na
  )
}
