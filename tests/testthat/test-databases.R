# fred_md() and fred_qd(), on small files shaped like the St. Louis Fed's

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

# A zip archive with these files, as bytes
zip_of <- function(files) {
  skip_if(!nzchar(Sys.which("zip")), "no zip program")
  dir <- withr::local_tempdir()
  for (f in names(files)) {
    dir.create(dirname(file.path(dir, f)), showWarnings = FALSE)
    writeLines(files[[f]], file.path(dir, f))
  }
  zipfile <- withr::local_tempfile(fileext = ".zip")
  withr::with_dir(dir, utils::zip(zipfile, names(files), flags = "-q"))
  readBin(zipfile, "raw", file.size(zipfile))
}

local_db_site <- function(..., env = parent.frame()) {
  withr::local_options(fred.cache_dir = withr::local_tempdir(.local_envir = env), .local_envir = env)
  httr2::local_mocked_responses(mock_db_site(list(...)), env = env)
}

test_that("the page lists the files, and a changed page is an error", {
  idx <- .fred_db_parse_index(db_page)
  csv <- idx[idx$kind == "csv", ]
  expect_setequal(paste(csv$db, csv$first, csv$rev),
                  c("md 2026-01 FALSE", "md 2026-02 FALSE", "md 2026-02 TRUE", "qd 2026-01 FALSE"))
  zip <- idx[idx$kind == "zip", ]
  expect_equal(nrow(zip), 3L)
  old <- zip[grepl("historical_fred-md", zip$url), ]
  expect_equal(c(old$first, old$last), c("1999-08", "2014-12"))
  expect_match(old$url, "^https://www.stlouisfed.org/-/media/.*&hash=ABC$")

  withr::local_options(fred.cache_dir = withr::local_tempdir())
  replies <- list("Found no list" = httr2::response(200L, body = charToRaw("<html>New design</html>")),
                  "empty reply" = httr2::response(200L), "HTTP 500" = httr2::response(500L))
  for (why in names(replies)) {
    httr2::local_mocked_responses(function(req) replies[[why]])
    expect_error(fred_md(), why, class = "fred_error_upstream")
  }
})

test_that("the latest vintage is read as published, from a reissued file if there is one", {
  again <- sub("100.000000", "99", md_lines, fixed = TRUE)
  local_db_site("2026-rev-02-md.csv" = again, "2026-02-md.csv" = md_lines)
  md <- fred_md()
  expect_equal(as.data.frame(md), data.frame(
    date = as.Date(c("1959-01-01", "1959-02-01", "1959-03-01", "1959-04-01")),
    RPI = c(99, 110, 121, NA), UNRATE = c(5, 5.5, 5.25, 6), `S&P 500` = c(55.1, 56, NA, NA),
    check.names = FALSE
  ), ignore_attr = TRUE)
  q <- attr(md, "fred_query")
  expect_equal(q$vintage, "2026-02")
  expect_equal(q$tcode, c(RPI = 5L, UNRATE = 2L, `S&P 500` = 1L))
  expect_match(utils::capture.output(print(md))[1L], "FRED-MD . vintage 2026-02 . 3 series . 4 months")
})

test_that("transform applies the codes and drops the first two dates", {
  local_db_site("2026-01-md.csv" = md_lines)
  x <- fred_md(vintage = "2026-01", transform = TRUE)
  expect_equal(x$date, as.Date(c("1959-03-01", "1959-04-01")))
  expect_equal(x$RPI, c(log(121) - log(110), NA))
  expect_equal(x$UNRATE, c(-0.25, 0.75))
})

test_that("quarters are dated by their first day, and long format has a row for each value", {
  local_db_site("2026-01-qd.csv" = qd_lines)
  qd <- fred_qd(format = "long")
  expect_equal(as.data.frame(qd), data.frame(
    date = rep(as.Date(c("1959-01-01", "1959-04-01", "1959-07-01", "1959-10-01")), 2L),
    series_id = rep(c("GDPC1", "UNRATE"), each = 4L),
    value = c(3352.1, 3427.7, 3430.1, 3439.8, 5.8, 5.1, 5.3, 5.6)
  ), ignore_attr = TRUE)
  expect_equal(attr(qd, "fred_query")$factors, c(GDPC1 = 0L, UNRATE = 1L))
})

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

test_that("a file that is not in the usual form is an error, and is not kept", {
  files <- list(
    "series names" = "<html>Maintenance</html>",
    "series names" = md_lines[1:2],
    "transformation codes" = md_lines[-2L],
    "a row starts with" = c(md_lines, "Note: revised,1,2,3"),
    "is not a number" = sub("5.25", "n/a", md_lines, fixed = TRUE),
    "a date appears twice" = c(md_lines, "4/1/1959,1,2,3"),
    "a series appears twice" = sub("UNRATE", "RPI", md_lines),
    "longer than" = c(md_lines, "5/1/1959,1,2,3,,4")
  )
  for (k in seq_along(files)) {
    local_db_site("2026-01-md.csv" = files[[k]])
    expect_error(fred_md(vintage = "2026-01"), names(files)[k], class = "fred_error_upstream")
    expect_length(list.files(fred_cache_dir(), "fred_md"), 0L)
  }
})

test_that("bad arguments and vintages are named", {
  local_db_site()
  for (bad in list("2020-13", "April 2020", 202004, c("2020-01", "2020-02"), NA_character_)) {
    expect_error(fred_md(vintage = bad), "`vintage` must be")
  }
  expect_error(fred_md(transform = "yes"), "`transform` must be")
  expect_error(fred_qd(format = "tall"), "`format` must be one of")
  expect_error(fred_qd(cache = NA), "`cache` must be")
  expect_error(fred_md(vintage = "1990-01"), "1999-08 to 2026-02", class = "fred_error_not_found")
  expect_error(fred_qd(vintage = as.Date("2017-01-31")), "2018-05 to 2026-01")
})

test_that("past vintages are found in the archives, however they name a month", {
  # As in the archives themselves; FRED-QD has one-digit months in 2019
  for (name in c("2015-01.csv", "FRED-MD_2015m01.csv", "FRED-MD-2015m01.csv",
                 "FRED-QD_2015m1.csv", "old/FRED-QD_2015m1.csv")) {
    other <- sub("5.25", "9.99", md_lines, fixed = TRUE)
    files <- stats::setNames(list(other, other, md_lines), c("FRED-MD_2015m11.csv", "2015-10.csv", name))
    local_db_site("fred-md-2015-01-to-2025-12.zip" = zip_of(files))
    expect_message(md <- fred_md(vintage = "2015-01"), "Downloading the archive")
    expect_equal(md$UNRATE, c(5, 5.5, 5.25, 6), info = name)
  }
  # The archive is kept, and used again without the site
  httr2::local_mocked_responses(function(req) stop("no internet"))
  expect_no_message(expect_equal(fred_md(vintage = "2015-10")$UNRATE[3L], 9.99))
  expect_error(fred_md(vintage = "2015-02"), "0 files for \"2015-02\"")
})

test_that("a page sent in place of the archive is not kept, and a damaged one is deleted", {
  local_db_site("fred-md-2015-01-to-2025-12.zip" = "<html>Maintenance</html>")
  expect_error(quiet(fred_md(vintage = "2020-04")), "did not send a zip", class = "fred_error_upstream")
  expect_length(list.files(fred_cache_dir(), pattern = "zip$"), 0L)
  whole <- zip_of(list("FRED-MD_2020m04.csv" = md_lines))
  local_db_site("fred-md-2015-01-to-2025-12.zip" = whole[seq_len(length(whole) %/% 2L)])
  expect_error(quiet(fred_md(vintage = "2020-04")), "damaged", class = "fred_error_upstream")
  expect_length(list.files(fred_cache_dir(), pattern = "zip$"), 0L)
})

test_that("when the site is down, what was downloaded can still be used", {
  local_db_site("2026-rev-02-md.csv" = md_lines)
  md <- fred_md()
  Sys.setFileTime(list.files(fred_cache_dir(), full.names = TRUE), as.POSIXct("2026-03-01 09:30"))
  httr2::local_mocked_responses(function(req) stop("no internet"))
  expect_warning(again <- fred_md(), "saved on 2026-03-01 09:30")
  expect_equal(again, md)
})
