# plot(), print(), summary() and [ for the package's tables

# Draw without a screen, and keep what was drawn
local_drawing <- function(env = parent.frame()) {
  grDevices::pdf(NULL)
  withr::defer(grDevices::dev.off(), envir = env)
  drawn <- list(lines = list(), dots = 0L, bands = NULL, ticks = NULL)
  local_mocked_bindings(
    lines = function(x, y, ...) drawn$lines[[length(drawn$lines) + 1L]] <<- y,
    points = function(x, y, ...) drawn$dots <<- drawn$dots + length(x),
    rect = function(xleft, ybottom, xright, ytop, ...) {
      drawn$bands <<- rbind(drawn$bands, data.frame(from = xleft, to = xright, low = ybottom, high = ytop))
    },
    axis.Date = function(side, ...) drawn$ticks <<- list(...)$at,
    .package = "graphics", .env = env
  )
  function() drawn
}

test_that("shading covers the months that FRED flags, and ticks are round dates", {
  drawn <- local_drawing()
  d <- seq(as.Date("2007-01-01"), as.Date("2010-12-01"), by = "month")
  plot(new_fred_tbl(data.frame(date = d, series_id = "A", value = seq_along(d))))
  expect_equal(format(as.Date(drawn()$bands$from)), "2008-01-01")
  expect_equal(format(as.Date(drawn()$bands$to)), "2009-07-01")
  expect_true(all(format(drawn()$ticks, "%d") == "01"))
})

test_that("a quarterly series beside a monthly one is drawn, and lone values show", {
  drawn <- local_drawing()
  d <- seq(as.Date("2024-01-01"), by = "month", length.out = 12L)
  plot(new_fred_tbl(data.frame(date = d, Q = c(1, NA, NA), M = c(1:9, NA, 11, NA))))
  expect_equal(drawn()$lines, list(c(1, 1, 1, 1), c(1:9, NA, 11, NA)))
  expect_equal(drawn()$dots, 1L)
})

test_that("a series as it stood on several dates has a line for each", {
  local_archive("GDPC1", gdp_archive)
  drawn <- local_drawing()
  days <- c("2022-05-01", "2022-08-01", "2022-12-01")
  panel <- do.call(rbind, lapply(days, function(d) fred_as_of("GDPC1", d)))
  expect_match(utils::capture.output(print(panel))[1L], "as of 3 dates")
  plot(panel)
  expect_length(drawn()$lines, 3L)
  twice <- rbind(fred_series("GDPC1"), fred_series("GDPC1"))
  expect_error(plot(twice), "more than one value")
})

test_that("a table with nothing to draw says why", {
  expect_error(plot(new_fred_tbl(data.frame(value = 1:3))), "without a `date`")
  none <- data.frame(date = as.Date(character(0L)), value = numeric(0L))
  expect_error(plot(new_fred_tbl(none)), "empty")
  one <- data.frame(date = as.Date("2024-01-01"), a = "x")
  expect_error(plot(new_fred_tbl(one)), "numeric")
  gone <- data.frame(date = as.Date("2024-01-01"), series_id = "A", value = NA_real_)
  local_drawing()
  expect_error(plot(new_fred_tbl(gone)), "missing")
})

test_that("limits can be set, and the legend goes to the emptiest corner", {
  grDevices::pdf(NULL)
  withr::defer(grDevices::dev.off())
  d <- seq(as.Date("2015-01-01"), as.Date("2026-07-01"), by = "quarter")
  x <- new_fred_tbl(data.frame(date = d, series_id = "A", value = seq_along(d)))
  expect_silent(plot(x, xlim = c("2020-01-01", "2022-01-01"), ylim = c(0, 50), recessions = FALSE))
  expect_equal(graphics::par("usr")[3:4], c(-2, 52))
  box <- function(where) {
    list(left = if (grepl("left", where)) 1 else 81, w = 19,
         top = if (grepl("top", where)) 100 else 20, h = 20)
  }
  up <- data.frame(date = 1:100, value = 1:100)
  high <- data.frame(date = 1:100, value = 95)
  expect_equal(.free_corner(list(up), box), "topleft")
  expect_equal(.free_corner(list(up, high), box), "bottomright")
})

test_that("taking part of a table works as for any data frame, and keeps the header", {
  plain <- data.frame(date = as.Date("2024-01-01") + 0:3, series_id = c("A", "A", "B", "B"), value = 1:4)
  x <- new_fred_tbl(plain, query = list(series_id = c("A", "B"), units = "pc1", transform = "yoy_pct"))
  bare <- function(y) {
    if (!is.data.frame(y)) return(y)
    attr(y, "fred_query") <- NULL
    as.data.frame(y)
  }
  expect_equal(bare(x["value"]), plain["value"])
  expect_equal(bare(x[2, ]), plain[2, ])
  expect_equal(bare(x[x$value > 1, "value"]), plain[plain$value > 1, "value"])
  expect_equal(bare(x[, 3, drop = FALSE]), plain[, 3, drop = FALSE])
  top <- function(y) utils::capture.output(print(y))[1L]
  expect_match(top(x), "^# FRED: 2 series . 4 obs . units=pc1 . transform=yoy_pct$")
  expect_match(top(x[x$series_id == "A", ]), "1 series . 2 obs")
  expect_output(expect_equal(unclass(summary(x)), unclass(summary(plain))), "date range: 2024-01-01 to 2024-01-04")
  expect_output(summary(x[0, ]), "rows: 0")
})

test_that("shading fills the plot on a log axis, and years that xlim adds", {
  drawn <- local_drawing()
  d <- seq(as.Date("2007-01-01"), as.Date("2010-12-01"), by = "month")
  x <- new_fred_tbl(data.frame(date = d, series_id = "A", value = seq(100, 1000, length.out = length(d))))
  plot(x, log = "y")
  expect_lte(drawn()$bands$low, 100)
  expect_gte(drawn()$bands$high, 1000)
  drawn <- local_drawing()
  plot(x, xlim = c("2000-01-01", "2010-12-01"))
  expect_equal(format(as.Date(drawn()$bands$from)), c("2001-04-01", "2008-01-01"))
  # A series with values below zero, and a legend to place
  two <- rbind(x, new_fred_tbl(data.frame(date = d, series_id = "B", value = rep(c(-50, 200, -50), each = 16))))
  drawn <- local_drawing()
  expect_no_error(suppressWarnings(plot(two, log = "y", ylim = c(1, 1000))))
  # and without limits, the axis covers the values that it can show
  drawn <- local_drawing()
  suppressWarnings(plot(two, log = "y"))
  expect_gt(drawn()$bands$low, 0)
  expect_gte(drawn()$bands$high, 1000)
})
