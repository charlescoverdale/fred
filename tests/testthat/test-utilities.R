make_long <- function(n = 30L) {
  d <- seq(as.Date("2020-01-01"), by = "month", length.out = n)
  rbind(
    data.frame(date = d, series_id = "A", value = seq_len(n) + 0.0),
    data.frame(date = d, series_id = "B", value = seq_len(n) * 2 + 0.0)
  )
}

make_wide <- function(n = 30L) {
  d <- seq(as.Date("2020-01-01"), by = "month", length.out = n)
  data.frame(date = d, A = seq_len(n) + 0.0, B = seq_len(n) * 2 + 0.0)
}

# ---- fred_event_window -----------------------------------------------------

test_that("fred_event_window adds event_date and days_from_event", {
  long <- make_long()
  ev <- as.Date(c("2020-06-01", "2021-01-01"))
  out <- fred_event_window(long, events = ev, window = c(-30L, 60L))
  expect_s3_class(out, "fred_tbl")
  expect_true(all(c("event_date", "days_from_event") %in% names(out)))
  expect_true(all(out$event_date %in% ev))
  expect_true(all(out$days_from_event >= -30L & out$days_from_event <= 60L))
})

test_that("fred_event_window works with wide format", {
  wide <- make_wide()
  ev <- as.Date("2020-06-01")
  out <- fred_event_window(wide, events = ev, window = c(0L, 90L))
  expect_s3_class(out, "fred_tbl")
  expect_true("A" %in% names(out))
  expect_true("event_date" %in% names(out))
})

test_that("fred_event_window returns empty when no observations match", {
  long <- make_long()
  out <- fred_event_window(long, events = as.Date("1900-01-01"),
                            window = c(-1L, 1L))
  expect_s3_class(out, "fred_tbl")
  expect_equal(nrow(out), 0L)
})

test_that("fred_event_window validates inputs", {
  long <- make_long()
  expect_error(fred_event_window(list()), "data frame")
  expect_error(fred_event_window(long, events = as.Date("2020-01-01"),
                                  window = c(10L)), "length-2")
  expect_error(fred_event_window(long, events = as.Date("2020-01-01"),
                                  window = c(10L, -10L)), "first element")
  expect_error(fred_event_window(long, events = character(0L)),
               "at least one date")
})

# ---- fred_aggregate --------------------------------------------------------

test_that("fred_aggregate aggregates long format to quarterly", {
  d <- seq(as.Date("2020-01-01"), as.Date("2022-12-31"), by = "month")
  long <- data.frame(date = d, series_id = "X", value = seq_along(d) + 0.0)
  out <- fred_aggregate(long, fun = "mean", by = "quarter")
  expect_s3_class(out, "fred_tbl")
  expect_equal(length(unique(out$date)), 12L)  # 3 years * 4 quarters
})

test_that("fred_aggregate aggregates wide format to year", {
  d <- seq(as.Date("2020-01-01"), as.Date("2021-12-31"), by = "month")
  wide <- data.frame(date = d, A = seq_along(d) + 0.0)
  out <- fred_aggregate(wide, fun = "sum", by = "year")
  expect_s3_class(out, "fred_tbl")
  expect_equal(nrow(out), 2L)
  expect_true("A" %in% names(out))
})

test_that("fred_aggregate validates fun and by", {
  long <- make_long()
  expect_error(fred_aggregate(long, fun = "bogus"), "must be one of")
  expect_error(fred_aggregate(long, by = "epoch"), "must be one of")
})

test_that("fred_aggregate first/last return correct values", {
  d <- seq(as.Date("2020-01-01"), as.Date("2020-12-31"), by = "day")
  long <- data.frame(date = d, series_id = "X", value = seq_along(d) + 0.0)
  first_q <- fred_aggregate(long, fun = "first", by = "quarter")
  last_q  <- fred_aggregate(long, fun = "last", by = "quarter")
  expect_lt(first_q$value[1L], last_q$value[1L])
})

# ---- fred_interpolate ------------------------------------------------------

test_that("fred_interpolate locf fills forward in long format", {
  d <- seq(as.Date("2020-01-01"), by = "day", length.out = 5L)
  long <- data.frame(date = d, series_id = "X",
                     value = c(1, NA, NA, 4, NA))
  out <- fred_interpolate(long, method = "locf")
  expect_equal(out$value, c(1, 1, 1, 4, 4))
})

test_that("fred_interpolate linear fills between observed points", {
  d <- seq(as.Date("2020-01-01"), by = "day", length.out = 5L)
  long <- data.frame(date = d, series_id = "X",
                     value = c(1, NA, NA, 4, NA))
  out <- fred_interpolate(long, method = "linear")
  expect_equal(out$value[1L], 1)
  expect_equal(out$value[4L], 4)
  expect_equal(out$value[2L], 2)  # halfway interpolation 1 -> 4
  expect_equal(out$value[3L], 3)
})

test_that("fred_interpolate works on wide format", {
  d <- seq(as.Date("2020-01-01"), by = "day", length.out = 4L)
  wide <- data.frame(date = d, A = c(1, NA, 3, NA), B = c(2, NA, NA, 8))
  out <- fred_interpolate(wide, method = "locf")
  expect_equal(out$A, c(1, 1, 3, 3))
  expect_equal(out$B, c(2, 2, 2, 8))
})

test_that("fred_interpolate validates method", {
  expect_error(fred_interpolate(make_long(), method = "magic"),
               "should be one of")
})

test_that("weeks start on Monday, across a year end", {
  # 30 December 2024 is a Monday
  d <- data.frame(date = as.Date("2024-12-28") + 0:9, series_id = "A", value = 1:10)
  w <- fred_aggregate(d, fun = "sum", by = "week")
  expect_equal(format(w$date), c("2024-12-23", "2024-12-30", "2025-01-06"))
  expect_equal(w$value, c(1 + 2, sum(3:9), 10))
})

test_that("a period with no values is NA whatever the function", {
  d <- data.frame(date = as.Date(c("2024-01-05", "2024-01-20", "2024-02-05")),
                  series_id = "A", value = c(NA, NA, 3))
  for (fun in c("mean", "sum", "first", "last", "median", "min", "max")) {
    expect_no_warning(m <- fred_aggregate(d, fun = fun))
    expect_equal(m$value, c(NA, 3), info = fun)
  }
})

test_that("first and last go by date, not by row", {
  d <- data.frame(date = as.Date(c("2024-01-31", "2024-01-01", "2024-01-15")),
                  series_id = "A", value = c(31, 1, 15))
  expect_equal(fred_aggregate(d, "last")$value, 31)
  expect_equal(fred_aggregate(d, "first")$value, 1)
})

test_that("series and vintages are aggregated apart", {
  g <- expand.grid(date = as.Date(c("2024-01-01", "2024-02-01")), series_id = c("B", "A"),
                   vintage_date = as.Date(c("2024-06-01", "2024-03-01")),
                   stringsAsFactors = FALSE)
  g$value <- seq_len(nrow(g))
  q <- fred_aggregate(g, "sum", "quarter")
  expect_equal(q$series_id, c("A", "A", "B", "B"))
  expect_equal(format(q$vintage_date), rep(c("2024-03-01", "2024-06-01"), 2L))
  expect_equal(q$value, c(7 + 8, 3 + 4, 5 + 6, 1 + 2))
  expect_error(fred_aggregate(g[setdiff(names(g), "vintage_date")]), "more than one value")
})

test_that("linear interpolation goes by date", {
  # 31 days to 1 February, 29 more to 1 March 2024
  d <- data.frame(date = as.Date(c("2024-01-01", "2024-02-01", "2024-03-01")),
                  series_id = "A", value = c(0, NA, 60))
  expect_equal(fred_interpolate(d, "linear")$value, c(0, 31, 60))
  shuffled <- fred_interpolate(d[c(3, 1, 2), ], "linear")
  expect_equal(shuffled$value, c(0, 31, 60))
})

test_that("by adds the months between quarterly observations", {
  q <- data.frame(date = as.Date(c("2024-01-01", "2024-04-01", "2024-07-01")),
                  series_id = "Q", value = c(100, 109, 100))
  m <- fred_interpolate(q, "locf", by = "month")
  expect_equal(format(m$date, "%m"), sprintf("%02d", 1:7))
  expect_equal(m$value, c(100, 100, 100, 109, 109, 109, 100))
  expect_equal(unique(m$series_id), "Q")
  linear <- fred_interpolate(q, "linear", by = "month")
  expect_equal(linear$value[2:3], 100 + 9 * c(31, 60) / 91)
  days <- fred_interpolate(q, "linear", by = "day")
  expect_equal(nrow(days), 183L)
})

test_that("empty and all-missing data come back as they went in", {
  none <- data.frame(date = as.Date(character(0L)), series_id = character(0L), value = numeric(0L))
  expect_equal(nrow(fred_aggregate(none)), 0L)
  expect_equal(nrow(fred_interpolate(none, "linear", by = "month")), 0L)
  gone <- data.frame(date = as.Date("2024-01-01") + 0:1, series_id = "A", value = NA_real_)
  expect_equal(fred_interpolate(gone, "locf")$value, c(NA_real_, NA_real_))
})

test_that("dates typed the wrong way round are refused", {
  d <- data.frame(date = c("01/02/2024", "15/02/2024"), series_id = "A", value = 1:2)
  expect_error(fred_aggregate(d), "date")
})
