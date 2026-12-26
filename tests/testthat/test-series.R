test_that("fred_series validates inputs", {
  expect_error(fred_series(123), "non-empty character")
  expect_error(fred_series(character(0L)), "non-empty character")
  expect_error(fred_series("GDP", units = "bad"), "must be one of")
  expect_error(fred_series("GDP", aggregation = "bad"), "must be one of")
})

test_that("fred_info validates inputs", {
  expect_error(fred_info(c("GDP", "UNRATE")), "single character string")
  expect_error(fred_info(123), "single character string")
})

test_that("fred_vintages validates inputs", {
  expect_error(fred_vintages(c("GDP", "UNRATE")), "single character string")
})

test_that("fred_series returns expected structure", {
  skip_without_key()

  df <- fred_series("GDP", from = "2020-01-01", to = "2021-01-01")
  expect_s3_class(df, "data.frame")
  expect_true(all(c("date", "series_id", "value") %in% names(df)))
  expect_true(all(df$series_id == "GDP"))
  expect_s3_class(df$date, "Date")
  expect_type(df$value, "double")
})

test_that("fred_series handles multiple series", {
  skip_without_key()

  df <- fred_series(c("GDP", "UNRATE"), from = "2020-01-01", to = "2021-01-01")
  expect_s3_class(df, "data.frame")
  expect_true(all(c("GDP", "UNRATE") %in% df$series_id))
})

test_that("fred_series supports unit transformations", {
  skip_without_key()

  df <- fred_series("GDP", from = "2020-01-01", to = "2021-01-01", units = "pch")
  expect_s3_class(df, "data.frame")
  expect_true(all(c("date", "series_id", "value") %in% names(df)))
})

test_that("fred_series supports frequency aggregation", {
  skip_without_key()

  df <- fred_series("DGS10", from = "2020-01-01", to = "2020-06-01",
                    frequency = "m")
  expect_s3_class(df, "data.frame")
})

test_that("fred_info returns expected structure", {
  skip_without_key()

  df <- fred_info("GDP")
  expect_s3_class(df, "data.frame")
  expect_true("id" %in% names(df))
  expect_true("title" %in% names(df))
})

test_that("fred_vintages returns expected structure", {
  skip_without_key()

  df <- fred_vintages("GDP")
  expect_s3_class(df, "data.frame")
  expect_true(all(c("series_id", "vintage_date") %in% names(df)))
  expect_s3_class(df$vintage_date, "Date")
})

obs_reply <- function(date, value) {
  list(count = length(date), observations = Map(function(d, v) {
    list(realtime_start = "2026-12-26", realtime_end = "2026-12-26", date = d, value = v)
  }, date, value, USE.NAMES = FALSE))
}

test_that("values arrive as numbers and \".\" as missing", {
  local_fred("series/observations" = obs_reply(c("2024-01-01", "2024-01-02", "2024-01-03"),
                                               c("4.05", ".", "-1e-3")))
  x <- fred_series("dgs10")
  expect_equal(x$value, c(4.05, NA, -0.001))
  expect_equal(unique(x$series_id), "DGS10")
  expect_s3_class(x$date, "Date")
})

test_that("a value that is not a number is an error", {
  local_fred("series/observations" = obs_reply("2024-01-01", "4,05"))
  expect_error(fred_series("DGS10"), "not a number", class = "fred_error_upstream")
})

test_that("the error names the series that FRED does not have", {
  local_fred("series/observations" = function(q) {
    if (q$series_id == "NOTASERIES") return("The series does not exist.")
    obs_reply("2024-01-01", "1")
  }, "series" = "The series does not exist.")
  expect_error(fred_series(c("GDP", "NOTASERIES")), "NOTASERIES", class = "fred_error_not_found")
  expect_error(fred_info("NOTASERIES"), "NOTASERIES", class = "fred_error_not_found")
})

test_that("dates are checked before FRED is asked", {
  asked <- local_fred()
  expect_error(fred_series("GDP", from = "01/02/2020"), "single date")
  expect_error(fred_series("GDP", from = "2020-02-30"), "single date")
  expect_error(fred_series("GDP", from = c("2020-01-01", "2021-01-01")), "single date")
  expect_error(fred_series("GDP", from = "2021-01-01", to = "2020-01-01"), "is after")
  expect_length(asked(), 0L)
})

test_that("a series with nothing in the range warns and keeps its column", {
  local_fred("series/observations" = function(q) {
    if (q$series_id == "B") obs_reply(character(0L), character(0L)) else obs_reply("2024-01-01", "1")
  })
  expect_warning(x <- fred_series(c("A", "B"), format = "wide"), "B")
  expect_named(x, c("date", "A", "B"))
  expect_equal(x$B, NA_real_)
  expect_warning(none <- fred_series("B"), "no observations")
  expect_equal(nrow(none), 0L)
  expect_named(none, c("date", "series_id", "value"))
})

test_that("a series asked for twice is fetched and returned once", {
  asked <- local_fred("series/observations" = obs_reply("2024-01-01", "1"))
  x <- fred_series(c("GDP", " gdp ", "GDP"))
  expect_equal(nrow(x), 1L)
  expect_length(asked(), 1L)
})

test_that("a damaged cached file is fetched again", {
  asked <- local_fred("series/observations" = obs_reply("2024-01-01", "1"))
  fred_series("GDP")
  file <- list.files(fred_cache_dir(), full.names = TRUE)
  expect_length(file, 1L)
  writeLines("half a file", file)
  expect_equal(fred_series("GDP")$value, 1)
  expect_length(asked(), 2L)
})
