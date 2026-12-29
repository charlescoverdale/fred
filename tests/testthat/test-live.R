# One short test for each function that downloads. Run every week by GitHub, never
# by CRAN: Sys.setenv(LIVE_CHECKS = "true"). Needs FRED_API_KEY.

live <- function(env = parent.frame()) {
  skip_if(Sys.getenv("LIVE_CHECKS") != "true", "LIVE_CHECKS is not set")
  withr::local_options(fred.cache_dir = withr::local_tempdir(.local_envir = env), .local_envir = env)
}

age <- function(date) as.numeric(Sys.Date() - max(date))

test_that("live: fred_series", {
  live()
  x <- fred_series(c("UNRATE", "DGS10"), from = "2010-01-01")
  # The highest unemployment rate of 2020 as it is today, and a Treasury yield
  expect_equal(max(x$value[x$series_id == "UNRATE" & format(x$date, "%Y") == "2020"]), 14.8)
  expect_equal(x$value[x$series_id == "DGS10" & x$date == as.Date("2020-03-09")], 0.54)
  expect_lt(age(x$date[x$series_id == "UNRATE"]), 100)
  expect_lt(age(x$date[x$series_id == "DGS10"]), 15)
  expect_error(fred_series("NOTASERIES"), "NOTASERIES", class = "fred_error_not_found")
})

test_that("live: fred_as_of, fred_first_release and fred_vintages", {
  live()
  # As the Bureau of Economic Analysis first announced growth
  g <- fred_first_release("GDPC1", from = "2020-01-01", to = "2022-12-31", units = "pca")
  expect_equal(round(g$value, 1),
               c(-4.8, -32.9, 33.1, 4.0, 6.4, 6.5, 2.0, 6.9, -1.4, -0.9, 2.6, 2.9))
  expect_equal(format(g$realtime_start[c(2, 9, 12)]), c("2020-07-30", "2022-04-28", "2023-01-26"))
  # The same from FRED's own list of first figures, and from one day's copy
  ours <- fred_first_release("GDPC1", from = "2010-01-01", to = "2020-12-31")
  theirs <- fred_request("series/observations", series_id = "GDPC1", output_type = 4,
                         observation_start = "2010-01-01", observation_end = "2020-12-31",
                         realtime_start = "1776-07-04", realtime_end = "9999-12-31")$observations
  expect_setequal(paste(ours$date, ours$value, ours$realtime_start),
                  vapply(theirs, function(o) paste(o$date, as.numeric(o$value), o$realtime_start), ""))
  day <- fred_as_of("GDPC1", "2022-04-28", from = "2022-01-01", units = "pca")
  expect_equal(day$value, g$value[g$date == as.Date("2022-01-01")])
  # A series with over 5,000 versions, which take three requests
  yield <- fred_first_release("DGS10", from = "2026-12-01", to = "2026-12-31", units = "chg")
  expect_equal(yield$value[yield$date == as.Date("2026-12-09")], -0.09)
  expect_equal(format(yield$realtime_start[yield$date == as.Date("2026-12-09")]), "2026-12-10")
  # All of GDP. The archive starts with the third quarter of 1991
  expect_warning(all <- fred_first_release("GDPC1", units = "pca"), "up to 1991-07-01")
  expect_equal(round(all$value[all$date == as.Date("2008-10-01")], 1), -3.8)
  v <- fred_vintages("GDPC1")$vintage_date
  expect_true(as.Date("2022-04-28") %in% v)
  expect_lt(age(v), 100)
  expect_error(fred_as_of("SP500", "2020-01-30"), class = "fred_error_no_vintage")
})

test_that("live: fred_info, fred_search and fred_release_dates", {
  live()
  info <- fred_info("GDP")
  expect_equal(info$title, "Gross Domestic Product")
  expect_equal(info$units, "Billions of Dollars")
  found <- suppressMessages(fred_search("unemployment rate", order_by = "popularity",
                                        filter_variable = "frequency", filter_value = "Monthly"))
  expect_true("UNRATE" %in% found$id)
  expect_equal(unique(found$frequency), "Monthly")
  d <- fred_release_dates(53)$date
  expect_true(as.Date("2020-07-30") %in% d)
  expect_lt(age(d), 100)
})

test_that("live: fred_md and fred_qd", {
  live()
  md <- fred_md()
  expect_equal(md$UNRATE[md$date == as.Date("1959-01-01")], 6)
  expect_lt(age(md$date), 120)
  expect_true(all(attr(md, "fred_query")$tcode %in% 1:7))
  qd <- fred_qd()
  expect_equal(round(qd$UNRATE[qd$date == as.Date("1959-01-01")], 2), 5.83)
  expect_lt(age(qd$date), 280)
  expect_setequal(unique(format(qd$date, "%m-%d")), c("01-01", "04-01", "07-01", "10-01"))
})

test_that("live: the recession table is up to date", {
  live()
  for (id in c("USREC", "USRECD")) {
    r <- fred_series(id)
    expect_equal(fred_recession_dates(flag = r$date)$in_recession, r$value == 1)
  }
})
