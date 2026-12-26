make_long <- function(n = 60L) {
  d <- seq(as.Date("2005-01-01"), by = "month", length.out = n)
  rbind(
    data.frame(date = d, series_id = "A", value = sin(seq_len(n) / 6)),
    data.frame(date = d, series_id = "B", value = cos(seq_len(n) / 6))
  )
}

make_wide <- function(n = 60L) {
  d <- seq(as.Date("2005-01-01"), by = "month", length.out = n)
  data.frame(date = d, A = sin(seq_len(n) / 6), B = cos(seq_len(n) / 6))
}

test_that("plot.fred_tbl runs without error on long format", {
  tbl <- new_fred_tbl(make_long(), query = list(series_id = c("A", "B")))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_silent(plot(tbl))
})

test_that("plot.fred_tbl runs without error on wide format", {
  tbl <- new_fred_tbl(make_wide(), query = list(series_id = c("A", "B"),
                                                format = "wide"))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_silent(plot(tbl))
})

test_that("plot.fred_tbl runs with recessions = FALSE", {
  tbl <- new_fred_tbl(make_wide(), query = list(series_id = "A"))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_silent(plot(tbl, recessions = FALSE))
})

test_that("plot.fred_tbl errors on missing date column", {
  bad <- new_fred_tbl(data.frame(value = 1:3))
  expect_error(plot(bad), "date")
})

test_that("plot.fred_tbl errors on empty fred_tbl", {
  empty <- new_fred_tbl(data.frame(date = as.Date(character(0L)),
                                    value = numeric(0L)))
  expect_error(plot(empty), "empty")
})

test_that("plot.fred_tbl errors on no numeric columns", {
  d <- as.Date("2020-01-01")
  bad <- new_fred_tbl(data.frame(date = d, label = "a",
                                  stringsAsFactors = FALSE))
  expect_error(plot(bad), "numeric")
})

test_that("plot.fred_tbl uses recession shading correctly", {
  d <- seq(as.Date("2007-01-01"), as.Date("2010-12-01"), by = "month")
  tbl <- new_fred_tbl(data.frame(date = d, A = seq_along(d) + 0.0))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_silent(plot(tbl, recessions = TRUE, legend = FALSE))
})

test_that("a panel has a line for each vintage, and every vintage at once is refused", {
  local_archive("GDPC1", gdp_archive)
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  lines <- 0L
  local_mocked_bindings(lines = function(...) lines <<- lines + 1L, .package = "graphics")
  plot(fred_real_time_panel("GDPC1", c("2022-05-01", "2022-08-01", "2022-12-01")))
  expect_equal(lines, 3L)
  expect_error(plot(fred_all_vintages("GDPC1")), "more than one value")
})

test_that("shading covers the recession months that FRED flags", {
  d <- seq(as.Date("2007-01-01"), as.Date("2010-12-01"), by = "month")
  tbl <- new_fred_tbl(data.frame(date = d, series_id = "A", value = seq_along(d) + 0))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  band <- NULL
  local_mocked_bindings(rect = function(xleft, ybottom, xright, ytop, ...) {
    band <<- rbind(band, data.frame(from = xleft, to = xright))
  }, .package = "graphics")
  plot(tbl)
  expect_equal(format(as.Date(band$from)), "2008-01-01")
  expect_equal(format(as.Date(band$to)), "2009-07-01")
})

test_that("a series with no values cannot be plotted, and says so", {
  tbl <- new_fred_tbl(data.frame(date = as.Date("2024-01-01"), series_id = "A", value = NA_real_))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_error(plot(tbl), "missing")
})

test_that("a quarterly series beside a monthly one is drawn, and lone values show", {
  d <- seq(as.Date("2024-01-01"), by = "month", length.out = 12L)
  wide <- new_fred_tbl(data.frame(date = d, Q = c(1, NA, NA), M = c(1:9, NA, 11, NA)))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  drawn <- list()
  dots <- 0L
  local_mocked_bindings(
    lines = function(x, y, ...) drawn[[length(drawn) + 1L]] <<- y,
    points = function(x, y, ...) dots <<- dots + length(x),
    .package = "graphics"
  )
  plot(wide)
  expect_equal(drawn[[1L]], c(1, 1, 1, 1))
  expect_equal(drawn[[2L]], c(1:9, NA, 11, NA))
  expect_equal(dots, 1L)
})

test_that("the axis has round dates, and limits can be set", {
  d <- seq(as.Date("2015-01-01"), as.Date("2026-07-01"), by = "quarter")
  tbl <- new_fred_tbl(data.frame(date = d, series_id = "A", value = seq_along(d) + 0))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  at <- NULL
  local_mocked_bindings(axis.Date = function(side, ...) at <<- list(...)$at, .package = "graphics")
  plot(tbl)
  expect_true(all(format(at, "%m-%d") == "01-01"))
  expect_silent(plot(tbl, xlim = c("2020-01-01", "2022-01-01"), ylim = c(0, 50), xaxt = "n"))
  expect_equal(par("usr")[3:4], c(-2, 52))
})

test_that("the legend goes to the emptiest corner", {
  d <- as.Date("2024-01-01") + 0:99
  box <- function(where) {
    list(left = as.numeric(d[if (grepl("left", where)) 1L else 81L]), w = 19,
         top = if (grepl("top", where)) 100 else 20, h = 20)
  }
  up <- data.frame(date = d, value = 1:100)
  high <- data.frame(date = d, value = 95)
  expect_equal(.free_corner(list(up), box), "topleft")
  expect_equal(.free_corner(list(up, high), box), "bottomright")
})
