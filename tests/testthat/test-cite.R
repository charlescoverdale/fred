test_that("fred_cite_series returns BibTeX by default", {
  out <- fred_cite_series("GDPC1")
  expect_type(out, "character")
  expect_match(out, "@misc\\{FRED_GDPC1_")
  expect_match(out, "Federal Reserve Bank of St\\. Louis")
  expect_match(out, "https://fred\\.stlouisfed\\.org/series/GDPC1")
})

test_that("fred_cite_series respects vintage_date", {
  out <- fred_cite_series("UNRATE", vintage_date = "2024-06-01",
                          format = "text")
  # Reading a 2024 vintage today is not the same as reading it in 2024
  expect_match(out, "vintage of 1 June 2024. ", fixed = TRUE)
  expect_match(out, sprintf("Accessed %s.", .long_date(Sys.Date())), fixed = TRUE)
  expect_match(out, "https://alfred.stlouisfed.org/series?seid=UNRATE", fixed = TRUE)
  expect_match(out, "Unemployment Rate [UNRATE]", fixed = TRUE)
  bib <- fred_cite_series("UNRATE", vintage_date = "2024-06-01", accessed = "2026-12-26")
  expect_match(bib, "urldate      = {2026-12-26}", fixed = TRUE)
  expect_match(bib, "year         = {2024}", fixed = TRUE)
})

test_that("dates in a citation are in English whatever the locale", {
  old <- Sys.getlocale("LC_TIME")
  on.exit(Sys.setlocale("LC_TIME", old), add = TRUE)
  suppressWarnings(Sys.setlocale("LC_TIME", "de_DE.UTF-8"))
  expect_equal(.long_date("2024-12-01"), "1 December 2024")
})

test_that("characters that mean something to BibTeX are escaped once", {
  expect_equal(.bibtex_escape("S&P 500 {x}_\\"), "S\\&P 500 \\{x\\}\\_\\textbackslash{}")
})

test_that("fetch_metadata names the producer, and stops for a series that is not there", {
  local_fred(
    "series" = function(q) {
      if (q$series_id != "GDPC1") return("The series does not exist.")
      list(seriess = list(list(id = "GDPC1", title = "Real Gross Domestic Product")))
    },
    "series/release" = list(releases = list(list(id = 53L, name = "Gross Domestic Product"))),
    "release/sources" = list(sources = list(
      list(id = 18L, name = "U.S. Bureau of Economic Analysis")
    ))
  )
  out <- fred_cite_series("GDPC1", fetch_metadata = TRUE)
  expect_match(out, "author       = {{U.S. Bureau of Economic Analysis}}", fixed = TRUE)
  expect_s3_class(fred_cite_series("GDPC1", format = "bibentry", fetch_metadata = TRUE),
                  "bibentry")
  expect_error(fred_cite_series("NOTASERIES", fetch_metadata = TRUE),
               class = "fred_error_not_found")
})

test_that("fred_cite_series text format is human readable", {
  out <- fred_cite_series("CPIAUCSL", format = "text")
  expect_match(out, "FRED, Federal Reserve Bank of St\\. Louis")
  expect_match(out, "CPIAUCSL")
})

test_that("fred_cite_series bibentry format returns bibentry object", {
  out <- fred_cite_series("PCEPI", format = "bibentry")
  expect_s3_class(out, "bibentry")
})

test_that("fred_cite_series rejects bad inputs", {
  expect_error(fred_cite_series(123), "single non-empty character")
  expect_error(fred_cite_series(""), "single non-empty character")
  expect_error(fred_cite_series(c("A", "B")), "single non-empty character")
})

test_that("fred_cite_series falls back to series ID without metadata fetch", {
  out <- fred_cite_series("XYZ_NONEXISTENT", format = "text")
  expect_match(out, "XYZ_NONEXISTENT")
})

test_that("fetch_metadata without an answer from FRED warns and cites offline", {
  withr::local_envvar(FRED_API_KEY = "")
  expect_warning(
    out <- fred_cite_series("GDPC1", fetch_metadata = TRUE, format = "text"),
    "no source"
  )
  expect_match(out, "Real Gross Domestic Product [GDPC1]", fixed = TRUE)
})
