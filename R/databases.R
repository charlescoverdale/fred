# FRED-MD and FRED-QD: McCracken and Ng's monthly and quarterly databases
# for macroeconomic research. The St. Louis Fed publishes them as CSV files
# on its research website, not through the FRED API, so no API key is used.

fred_db_page <- "https://www.stlouisfed.org/research/economists/mccracken/fred-databases"
fred_db_host <- "https://www.stlouisfed.org"

#' FRED-MD: about 125 monthly US series in one table
#'
#' FRED-MD is a table of about 125 monthly US series, from industrial production
#' to share prices, chosen by Michael McCracken and Serena Ng for research on
#' the whole economy and kept up to date by the St. Louis Fed. [fred_qd()] gives
#' FRED-QD, the quarterly one. Neither needs an API key.
#'
#' A new version, called a vintage, comes out each month, and old ones stay
#' available back to August 1999. So a forecast can be tested on the figures there
#' were at the time. Vintages from past years are in zip archives of 20 to 50 MB.
#' The first request for one downloads its archive and keeps it.
#'
#' Most statistical methods need series that do not trend. The database gives
#' each series a code that says how to change it, and `transform = TRUE` applies
#' them:
#'
#' | Code | The series becomes |
#' |---|---|
#' | 1 | Itself |
#' | 2 | Its change |
#' | 3 | The change of its change |
#' | 4 | Its natural log |
#' | 5 | The change of its log |
#' | 6 | The change of the change of its log |
#' | 7 | The change of its percent change |
#'
#' This follows the authors' own code: the first two dates are dropped, and a
#' series coded 4, 5 or 6 that is ever zero or negative becomes `NA` throughout.
#' Their code also removes outliers. This function does not.
#'
#' @param vintage The vintage to download: a `"YYYY-MM"` string or a `Date`, of
#'   which only the year and month count. `NULL`, the default, is the latest.
#' @param transform `TRUE` applies the codes. `FALSE`, the default, gives the
#'   series as published.
#' @param format `"wide"` (the default) gives a row for each date and a column for
#'   each series. `"long"` gives a row for each date and series.
#' @param cache `TRUE` (the default) keeps each vintage once it is downloaded, and
#'   looks for a new one once a day. `FALSE` downloads again and replaces the
#'   saved copy. See [clear_cache()].
#'
#' @return A data frame of class `fred_tbl`. Wide: `date` and a numeric column for
#'   each series, named as in the source file. Long: `date`, `series_id` and
#'   `value`. The codes are in `attr(x, "fred_query")$tcode`, a named integer
#'   vector, and the vintage is in `attr(x, "fred_query")$vintage`.
#'
#' @source [FRED Databases](https://www.stlouisfed.org/research/economists/mccracken/fred-databases),
#'   Federal Reserve Bank of St. Louis.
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
#'   # The latest vintage, as published
#'   md <- fred_md()
#'
#'   # Changed by the codes, ready for a factor model
#'   x <- fred_md(transform = TRUE)
#'
#'   # The codes
#'   head(attr(md, "fred_query")$tcode)
#' })
#' options(op)
#' }
fred_md <- function(vintage = NULL, transform = FALSE,
                    format = c("wide", "long"), cache = TRUE) {
  format <- check_format(format, c("wide", "long"))
  fred_db("md", vintage, transform, format, cache)
}


#' FRED-QD: about 245 quarterly US series in one table
#'
#' FRED-QD is the quarterly companion of [fred_md()], with vintages back to May
#' 2018. It works the same way: see there for vintages and codes. It needs no API
#' key.
#'
#' The file dates a quarter by its last month, so that `3/1/1959` is the first
#' quarter of 1959. The result dates it by its first day, `1959-01-01`, as
#' [fred_series()] does, so the two can be joined.
#'
#' @inheritParams fred_md
#'
#' @return As for [fred_md()]. `attr(x, "fred_query")$factors` is 1 for the
#'   series that Stock and Watson (2012) used to estimate factors, and 0 for the
#'   rest.
#'
#' @inherit fred_md source
#'
#' @references
#' McCracken, M. W. and Ng, S. (2020). FRED-QD: A Quarterly Database for
#' Macroeconomic Research. NBER Working Paper 26872. \doi{10.3386/w26872}
#'
#' Stock, J. H. and Watson, M. W. (2012). Disentangling the Channels of the
#' 2007-2009 Recession. NBER Working Paper 18094. \doi{10.3386/w18094}
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   qd <- fred_qd(format = "long")
#'   x <- fred_qd(transform = TRUE)
#' })
#' options(op)
#' }
fred_qd <- function(vintage = NULL, transform = FALSE,
                    format = c("wide", "long"), cache = TRUE) {
  format <- check_format(format, c("wide", "long"))
  fred_db("qd", vintage, transform, format, cache)
}


#' Shared worker for fred_md() and fred_qd()
#' @noRd
fred_db <- function(db, vintage, transform, format, cache, call = parent.frame()) {
  check_flag(transform, "transform", call = call)
  check_flag(cache, "cache", call = call)
  vintage <- .fred_db_vintage(vintage, call = call)

  src <- .fred_db_locate(db, vintage, cache, call = call)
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
    dataset = .fred_db_label(db),
    vintage = src$vintage,
    transform = if (transform) "tcode" else NULL,
    format = format,
    tcode = parsed$tcode,
    factors = parsed$factors,
    source = src$url
  ))
}


#' @noRd
.fred_db_label <- function(db) c(md = "FRED-MD", qd = "FRED-QD")[[db]]


#' Check a vintage and return it as "YYYY-MM"
#' @noRd
.fred_db_vintage <- function(vintage, call = parent.frame()) {
  if (is.null(vintage)) return(NULL)
  bad <- function() {
    cli::cli_abort(c(
      "{.arg vintage} must be a single {.val YYYY-MM} string or a {.cls Date}.",
      "i" = "For example {.code vintage = \"2020-04\"}."
    ), call = call)
  }
  if (!is.atomic(vintage) || length(vintage) != 1L || is.na(vintage)) bad()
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
  resp <- fred_perform(httr2::request(url), "the St. Louis Fed website")
  status <- httr2::resp_status(resp)
  if (status >= 400L) {
    kind <- if (status %in% c(404L, 410L)) "fred_error_not_found" else "fred_error_upstream"
    cli::cli_abort(c(
      "The St. Louis Fed website returned HTTP {status}.",
      "i" = "URL: {.url {url}}"
    ), class = c(kind, "fred_error"), call = NULL)
  }
  if (!httr2::resp_has_body(resp)) {
    cli::cli_abort(c(
      "The St. Louis Fed website sent an empty reply. Try again later.",
      "i" = "URL: {.url {url}}"
    ), class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
  httr2::resp_body_raw(resp)
}


#' List the FRED-MD and FRED-QD files offered on the St. Louis Fed page
#'
#' Cached for `fred_cache_ttl()` hours, since a new vintage appears each
#' month.
#' @noRd
.fred_db_index <- function(cache = TRUE) {
  fred_cached("fred_db_index", cache, what = "the list of FRED-MD and FRED-QD files",
              download = function() {
    idx <- .fred_db_parse_index(rawToChar(.fred_db_fetch(fred_db_page)))
    if (!all(c("md", "qd") %in% idx$db)) {
      cli::cli_abort(c(
        "Found no list of FRED-MD and FRED-QD files on the St. Louis Fed page.",
        "i" = "The page may have changed: {.url {fred_db_page}}",
        "i" = "Please report this at {.url https://github.com/charlescoverdale/fred/issues}."
      ), class = c("fred_error_upstream", "fred_error"), call = NULL)
    }
    idx
  })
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
.fred_db_locate <- function(db, vintage, cache, call = parent.frame()) {
  idx <- .fred_db_index(cache)
  idx <- idx[idx$db == db, , drop = FALSE]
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
  label <- .fred_db_label(db)
  cli::cli_abort(c(
    "There is no {label} vintage for {.val {vintage}}.",
    "i" = "They run from {min(idx$first)} to {max(idx$last)}."
  ), class = c("fred_error_not_found", "fred_error"), call = call)
}


#' Read a vintage, from the cache or the website, and parse it
#' @noRd
.fred_db_load <- function(db, src, cache) {
  key <- sprintf("fred_%s_%s%s", db, src$vintage, if (src$rev) "_rev" else "")
  # A vintage does not change, so a saved copy never goes out of date
  fred_cached(key, cache, ttl = Inf, what = paste(.fred_db_label(db), src$vintage),
              download = function() {
    lines <- if (src$zip) {
      .fred_db_from_zip(src, cache)
    } else {
      .fred_db_lines(rawToChar(.fred_db_fetch(src$url)))
    }
    .fred_db_parse(lines, db)
  })
}


#' Split file text into lines
#' @noRd
.fred_db_lines <- function(text) {
  strsplit(text, "\r?\n")[[1L]]
}


#' Extract one vintage from a historical zip archive
#'
#' Member names vary between archives: `2015-01.csv`, `FRED-MD_2025m12.csv`,
#' `FRED-MD-2025m08.csv`, `FRED-QD_2018m05.csv`, `FRED-QD_2019m1.csv`,
#' sometimes inside a folder.
#' @noRd
.fred_db_from_zip <- function(src, cache) {
  zipfile <- .fred_db_archive(src$url, cache)
  name <- basename(zipfile)
  damaged <- function(...) {
    unlink(zipfile)
    cli::cli_abort(c(
      "The archive {.file {name}} is damaged, and has been deleted.",
      "i" = "Try again to download a new copy."
    ), class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
  members <- tryCatch(utils::unzip(zipfile, list = TRUE)$Name,
                      error = damaged, warning = damaged)
  yyyy <- substr(src$vintage, 1L, 4L)
  mm <- sub("^0", "0?", substr(src$vintage, 6L, 7L))
  hit <- grep(sprintf("(^|[^0-9])%s[-m]%s\\.csv$", yyyy, mm), members, value = TRUE)
  if (length(hit) != 1L) {
    cli::cli_abort(
      "The archive {.file {name}} has {length(hit)} file{?s} for {.val {src$vintage}}, not one.",
      class = c("fred_error_not_found", "fred_error"), call = NULL
    )
  }

  exdir <- tempfile("fred_db_")
  on.exit(unlink(exdir, recursive = TRUE), add = TRUE)
  tryCatch({
    out <- utils::unzip(zipfile, files = hit, exdir = exdir, junkpaths = TRUE)
    readLines(out, warn = FALSE)
  }, error = damaged, warning = damaged)
}


#' Download a zip archive, or find the saved one
#' @return Its path.
#' @noRd
.fred_db_archive <- function(url, cache) {
  name <- basename(sub("[?#].*$", "", url))
  file <- file.path(fred_cache_dir(), name)
  if (cache && file.exists(file)) return(file)

  cli::cli_inform(c("i" = "Downloading the archive {.file {name}} (20 to 50 MB). It is kept, so this happens once."))
  body <- .fred_db_fetch(url)
  if (!identical(body[1:2], charToRaw("PK"))) {
    cli::cli_abort(c(
      "The St. Louis Fed website did not send a zip archive. Try again later.",
      "i" = "URL: {.url {url}}"
    ), class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
  if (!fred_save(file, function(part) writeBin(body, part))) {
    file <- file.path(tempdir(), name)
    writeBin(body, file)
  }
  file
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
  label <- .fred_db_label(db)
  bad <- function(why) {
    cli::cli_abort(c(
      "The {label} file is not in the usual form: {why}.",
      "i" = "The St. Louis Fed website may be down or may have changed. Try again later."
    ), class = c("fred_error_upstream", "fred_error"), call = NULL)
  }
  lines <- lines[nzchar(gsub("[,[:space:]]", "", lines))]
  fields <- lapply(strsplit(lines, ",", fixed = TRUE), trimws)
  if (length(fields) < 3L || !identical(tolower(fields[[1L]][1L]), "sasdate")) {
    bad("it does not start with a row of series names")
  }
  header <- fields[[1L]]
  n <- length(header)
  cells <- vapply(fields[-1L], function(f) f[seq_len(n)], character(n))
  cells <- matrix(cells, ncol = n, byrow = TRUE)
  cells[is.na(cells)] <- ""
  if (any(vapply(fields, function(f) any(nzchar(f[-seq_len(n)])), logical(1L)))) {
    bad("a row is longer than the row of names")
  }

  first <- cells[, 1L]
  dates <- .fred_db_dates(first)
  codes <- grepl("^(transform|factors)", first, ignore.case = TRUE)
  if (any(is.na(dates) & !codes)) {
    bad(paste("a row starts with", dQuote(first[is.na(dates) & !codes][1L], FALSE)))
  }
  if (anyNA(dates[!codes]) || anyDuplicated(dates[!codes])) bad("a date appears twice")

  cols <- which(nzchar(header))[-1L]
  ids <- header[cols]
  if (anyDuplicated(ids)) bad("a series appears twice")
  number <- function(x) {
    out <- suppressWarnings(as.numeric(x))
    odd <- x[is.na(out) & nzchar(x)]
    if (length(odd)) bad(paste(dQuote(odd[1L], FALSE), "is not a number"))
    out
  }
  code_row <- function(name) {
    i <- grep(paste0("^", name), first, ignore.case = TRUE)
    if (length(i) != 1L) return(NULL)
    stats::setNames(as.integer(number(cells[i, cols])), ids)
  }
  tcode <- code_row("transform")
  if (is.null(tcode)) bad("it has no row of transformation codes")

  values <- cells[!codes, cols, drop = FALSE]
  values <- matrix(number(values), nrow = nrow(values), dimnames = list(NULL, ids))
  d <- dates[!codes]
  if (db == "qd") {
    # FRED-QD dates a quarter by its last month (3/1/1959 is 1959 Q1);
    # FRED dates it by its first day.
    lt <- as.POSIXlt(d)
    lt$mon <- (lt$mon %/% 3L) * 3L
    lt$mday <- 1L
    d <- as.Date(lt)
  }

  list(date = d, values = values, tcode = tcode, factors = code_row("factors"))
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
