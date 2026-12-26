# Offline fixtures shaped like the St. Louis Fed page and files ----------

db_page <- paste0(
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/monthly/2026-01-md.csv">Jan</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/monthly/2026-02-md.csv">Feb</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/monthly/2026-02-md.csv">Feb again</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/monthly/2026-rev-02-md.csv">Feb rev</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/quarterly/2026-01-qd.csv">Jan</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/historical-vintages-of-fred-md-2015-01-to-2025-12.zip">MD zip</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/historical_fred-md.zip?sc_lang=en&amp;hash=ABC">old MD zip</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/historical-vintages-of-fred-qd-2018-05-to-2025-12.zip">QD zip</a>',
  '<a href="/-/media/project/frbstl/stlouisfed/research/fred-md/fred-md_appendix0324.zip?sc_lang=en">appendix</a>',
  '<a href="/research/economists/mccracken">home</a>'
)

md_lines <- c(
  "sasdate,RPI,UNRATE,S&P 500,",
  "Transform:,5,2,1,",
  "01/01/1959,  100.000000,  5.0,  55.1",
  "02/01/1959,  110.000000,  5.5,  56.0",
  "3/1/1959,121,5.25,",
  "4/1/1959,,6",
  ",,,,",
  ""
)

qd_lines <- c(
  "sasdate,GDPC1,UNRATE",
  "factors,0,1",
  "transform,5,1",
  "3/1/1959,3352.1,5.8",
  "6/1/1959,3427.7,5.1",
  "9/1/1959,3430.1,5.3",
  "12/1/1959,3439.8,5.6",
  ",,"
)

mock_db_site <- function(files) {
  function(req) {
    url <- req$url
    if (grepl("fred-databases$", url)) {
      return(httr2::response(status_code = 200L, body = charToRaw(db_page)))
    }
    for (pattern in names(files)) {
      if (grepl(pattern, url, fixed = TRUE)) {
        body <- files[[pattern]]
        if (is.character(body)) body <- charToRaw(paste(body, collapse = "\r\n"))
        return(httr2::response(status_code = 200L, body = body))
      }
    }
    httr2::response(status_code = 404L)
  }
}


# Index ----------------------------------------------------------------

test_that("the page index finds vintage files and archives", {
  idx <- .fred_db_parse_index(db_page)

  csv <- idx[idx$kind == "csv", ]
  expect_setequal(paste(csv$db, csv$first, csv$rev),
                  c("md 2026-01 FALSE", "md 2026-02 FALSE", "md 2026-02 TRUE",
                    "qd 2026-01 FALSE"))
  expect_true(all(startsWith(idx$url, "https://www.stlouisfed.org/-/media/")))

  zip <- idx[idx$kind == "zip", ]
  expect_equal(nrow(zip), 3L)
  old <- zip[grepl("historical_fred-md", zip$url), ]
  expect_equal(old$first, "1999-08")
  expect_equal(old$last, "2014-12")
  expect_true(grepl("&hash=ABC", old$url, fixed = TRUE))
  expect_false(any(grepl("appendix", idx$url)))
})


# Parsing --------------------------------------------------------------

test_that("FRED-MD files parse into dates, values and codes", {
  p <- .fred_db_parse(md_lines, "md")
  expect_equal(p$date, as.Date(c("1959-01-01", "1959-02-01",
                                 "1959-03-01", "1959-04-01")))
  expect_equal(colnames(p$values), c("RPI", "UNRATE", "S&P 500"))
  expect_equal(p$tcode, c(RPI = 5L, UNRATE = 2L, `S&P 500` = 1L))
  expect_null(p$factors)
  expect_equal(p$values[, "RPI"], c(100, 110, 121, NA))
  expect_equal(p$values[, "S&P 500"], c(55.1, 56.0, NA, NA))
})

test_that("FRED-QD files parse factors and move dates to the quarter start", {
  p <- .fred_db_parse(qd_lines, "qd")
  expect_equal(p$date, as.Date(c("1959-01-01", "1959-04-01",
                                 "1959-07-01", "1959-10-01")))
  expect_equal(p$tcode, c(GDPC1 = 5L, UNRATE = 1L))
  expect_equal(p$factors, c(GDPC1 = 0L, UNRATE = 1L))
})

test_that("a file without transformation codes is an error", {
  expect_error(.fred_db_parse(md_lines[-2], "md"), "transformation codes")
  expect_error(.fred_db_parse(c("sasdate,RPI"), "md"), "empty or malformed")
})


# Transformations ------------------------------------------------------

test_that("each transformation code matches prepare_missing.m", {
  x <- c(100, 110, 121, 133.1)
  lx <- log(x)
  expect_equal(.fred_tcode(x, 1L), x)
  expect_equal(.fred_tcode(x, 2L), c(NA, 10, 11, 12.1))
  expect_equal(.fred_tcode(x, 3L), c(NA, NA, 1, 1.1))
  expect_equal(.fred_tcode(x, 4L), lx)
  expect_equal(.fred_tcode(x, 5L), c(NA, diff(lx)))
  expect_equal(.fred_tcode(x, 6L), c(NA, NA, diff(diff(lx))))
  expect_equal(.fred_tcode(x, 7L), c(NA, NA, 0, 0))
})

test_that("log codes return all NA for a series that is ever non-positive", {
  x <- c(1, -1, 2, 3)
  for (code in 4:6) {
    expect_true(all(is.na(.fred_tcode(x, code))))
  }
  expect_true(all(is.na(.fred_tcode(c(NA_real_, NA_real_), 5L))))
  expect_true(all(is.na(.fred_tcode(c(1, 2), NA_integer_))))
})

test_that("an invalid code warns and gives NA", {
  m <- matrix(1:4 + 0, ncol = 2, dimnames = list(NULL, c("A", "B")))
  expect_warning(out <- .fred_db_transform(m, c(A = 1L, B = 9L)), "B")
  expect_equal(out[, "A"], c(1, 2))
  expect_true(all(is.na(out[, "B"])))
})


# Arguments ------------------------------------------------------------

test_that("vintage accepts YYYY-MM, YYYY-MM-DD and Date", {
  expect_null(.fred_db_vintage(NULL))
  expect_equal(.fred_db_vintage("2020-04"), "2020-04")
  expect_equal(.fred_db_vintage("2020-04-17"), "2020-04")
  expect_equal(.fred_db_vintage(as.Date("2020-04-17")), "2020-04")
  for (bad in list("2020-13", "April 2020", 202004, c("2020-01", "2020-02"),
                   NA_character_)) {
    expect_error(.fred_db_vintage(bad), "YYYY-MM")
  }
})

test_that("transform must be TRUE or FALSE", {
  expect_error(fred_md(transform = "yes"), "TRUE")
  expect_error(fred_md(transform = NA), "TRUE")
})


# End to end with mocked responses -------------------------------------

test_that("fred_md returns the latest vintage, preferring a reissued file", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  rev <- md_lines
  rev[3] <- "01/01/1959,99,5.0,55.1"
  httr2::local_mocked_responses(mock_db_site(list(
    "2026-rev-02-md.csv" = rev,
    "2026-02-md.csv" = md_lines
  )))

  md <- fred_md()
  expect_s3_class(md, "fred_tbl")
  expect_equal(names(md), c("date", "RPI", "UNRATE", "S&P 500"))
  expect_equal(md$RPI[1], 99)
  q <- attr(md, "fred_query")
  expect_equal(q$dataset, "FRED-MD")
  expect_equal(q$vintage, "2026-02")
  expect_true(grepl("2026-rev-02-md.csv", q$source, fixed = TRUE))
  expect_equal(q$tcode[["RPI"]], 5L)
  expect_match(.fred_tbl_header(md), "FRED-MD \u00b7 vintage 2026-02 \u00b7 3 series \u00b7 4 months")
})

test_that("transform = TRUE applies codes and drops the first two dates", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  httr2::local_mocked_responses(mock_db_site(list("2026-01-md.csv" = md_lines)))

  x <- fred_md(vintage = "2026-01", transform = TRUE)
  expect_equal(x$date, as.Date(c("1959-03-01", "1959-04-01")))
  expect_equal(x$RPI, c(log(121) - log(110), NA))
  expect_equal(x$UNRATE, c(-0.25, 0.75))
  expect_match(.fred_tbl_header(x), "transformed")
})

test_that("long format has date, series_id and value", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  httr2::local_mocked_responses(mock_db_site(list("2026-01-qd.csv" = qd_lines)))

  qd <- fred_qd(format = "long")
  expect_equal(names(qd), c("date", "series_id", "value"))
  expect_equal(nrow(qd), 8L)
  expect_equal(unique(qd$series_id), c("GDPC1", "UNRATE"))
  expect_equal(attr(qd, "fred_query")$factors, c(GDPC1 = 0L, UNRATE = 1L))
  expect_match(.fred_tbl_header(qd), "FRED-QD .* 2 series .* 4 quarters")
})

test_that("a cached vintage is reused without touching the network", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  local({
    httr2::local_mocked_responses(mock_db_site(list("2026-01-md.csv" = md_lines)))
    fred_md(vintage = "2026-01")
  })
  httr2::local_mocked_responses(function(req) stop("network used"))
  expect_equal(fred_md(vintage = "2026-01")$RPI, c(100, 110, 121, NA))
})

test_that("an unavailable vintage names the available range", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  httr2::local_mocked_responses(mock_db_site(list()))
  expect_error(fred_md(vintage = "1990-01"), "1999-08 to 2026-02")
  expect_error(fred_qd(vintage = "2017-01"), "2018-05 to 2026-01")
})

test_that("an HTTP error from the website is reported", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  httr2::local_mocked_responses(function(req) httr2::response(status_code = 500L))
  expect_error(fred_md(), "HTTP 500")
})

test_that("past vintages are read from the archive and the archive is cached", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  skip_if(!nzchar(Sys.which("zip")), "no zip program")
  withr::local_options(fred.cache_dir = withr::local_tempdir())

  src <- withr::local_tempdir()
  writeLines(md_lines, file.path(src, "FRED-MD_2020m04.csv"))
  zipfile <- file.path(withr::local_tempdir(), "archive.zip")
  withr::with_dir(src, utils::zip(zipfile, "FRED-MD_2020m04.csv", flags = "-q"))
  zip_bytes <- readBin(zipfile, "raw", file.size(zipfile))

  httr2::local_mocked_responses(mock_db_site(list(
    "fred-md-2015-01-to-2025-12.zip" = zip_bytes
  )))
  expect_message(md <- fred_md(vintage = "2020-04"), "Downloading")
  expect_equal(attr(md, "fred_query")$vintage, "2020-04")
  expect_equal(md$UNRATE, c(5.0, 5.5, 5.25, 6))
  expect_true(file.exists(file.path(
    getOption("fred.cache_dir"),
    "historical-vintages-of-fred-md-2015-01-to-2025-12.zip"
  )))
  expect_error(fred_md(vintage = "2020-05"), "not in the archive")
})


test_that("every way the archives name a month is found", {
  # As in the archives themselves; 2019 has one-digit months
  for (name in c("2015-01.csv", "FRED-MD_2015m01.csv", "FRED-MD-2015m01.csv",
                 "FRED-QD_2015m1.csv", "old/FRED-QD_2015m1.csv")) {
    dir <- withr::local_tempdir()
    dir.create(file.path(dir, "old"))
    skip_if(!nzchar(Sys.which("zip")), "no zip program")
    decoys <- c("FRED-MD_2015m11.csv", "2015-10.csv")
    for (f in decoys) writeLines(sub("5.25", "9.99", md_lines), file.path(dir, f))
    writeLines(md_lines, file.path(dir, name))
    zipfile <- withr::local_tempfile(fileext = ".zip")
    withr::with_dir(dir, utils::zip(zipfile, c(decoys, name), flags = "-q"))
    bytes <- readBin(zipfile, "raw", file.size(zipfile))
    withr::local_options(fred.cache_dir = withr::local_tempdir())
    httr2::local_mocked_responses(mock_db_site(list("fred-md-2015-01-to-2025-12.zip" = bytes)))
    md <- quiet(fred_md(vintage = "2015-01"))
    expect_equal(md$UNRATE, c(5, 5.5, 5.25, 6), info = name)
  }
})

test_that("a page sent in place of the archive is not kept", {
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  httr2::local_mocked_responses(mock_db_site(list(
    "fred-md-2015-01-to-2025-12.zip" = "<html>Maintenance</html>"
  )))
  expect_error(quiet(fred_md(vintage = "2020-04")), "zip", class = "fred_error_upstream")
  expect_length(list.files(fred_cache_dir(), pattern = "zip$"), 0L)
})

test_that("an empty reply from the website is an error", {
  withr::local_options(fred.cache_dir = withr::local_tempdir())
  httr2::local_mocked_responses(function(req) httr2::response(200L))
  expect_error(fred_md(), "empty reply", class = "fred_error_upstream")
})


# Printing -------------------------------------------------------------

test_that("a wide panel prints only a corner", {
  df <- as.data.frame(matrix(1, nrow = 30, ncol = 25))
  df <- cbind(date = as.Date("2000-01-01") + 0:29, df)
  x <- new_fred_tbl(df, query = list(dataset = "FRED-MD", vintage = "2026-01"))
  out <- capture.output(print(x))
  expect_match(out[1], "FRED-MD")
  expect_true(any(grepl("18 more columns and 20 more rows", out)))
  expect_lt(length(out), 20L)
})

test_that("the manifest records dataset and source", {
  x <- new_fred_tbl(data.frame(date = as.Date("2000-01-01"), A = 1),
                    query = list(dataset = "FRED-MD", vintage = "2026-01",
                                 source = "https://example.org/2026-01-md.csv"))
  m <- fred_manifest(md = x)
  expect_match(m, "dataset: FRED-MD")
  expect_match(m, "source: https://example.org/2026-01-md.csv")
})


# Live -----------------------------------------------------------------

test_that("live: the latest FRED-MD and FRED-QD vintages download", {
  skip_on_cran()
  skip_if_offline("www.stlouisfed.org")
  withr::local_options(fred.cache_dir = withr::local_tempdir())

  md <- fred_md()
  q <- attr(md, "fred_query")
  expect_gt(ncol(md), 100L)
  expect_equal(length(q$tcode), ncol(md) - 1L)
  expect_true(all(q$tcode %in% 1:7))
  expect_true(q$vintage >= "2026-11")

  qd <- fred_qd()
  expect_gt(ncol(qd), 200L)
  expect_setequal(unique(format(qd$date, "%m")), c("01", "04", "07", "10"))
})
