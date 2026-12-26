# What the package returns against what FRED, the Bureau of Economic Analysis and
# the Bureau of Labor Statistics published. Past vintages do not change, so the
# numbers here are fixed. Needs an API key.

live_cache <- function(env = parent.frame()) {
  skip_without_key()
  withr::local_options(fred.cache_dir = withr::local_tempdir(.local_envir = env),
                       .local_envir = env)
}

test_that("live: GDP growth is what the BEA first announced", {
  live_cache()
  g <- fred_first_release("GDPC1", from = "2020-01-01", to = "2022-12-31", units = "pca")
  expect_equal(round(g$value, 1),
               c(-4.8, -32.9, 33.1, 4.0, 6.4, 6.5, 2.0, 6.9, -1.4, -0.9, 2.6, 2.9))
  expect_equal(format(g$realtime_start[c(2, 9, 12)]),
               c("2020-07-30", "2022-04-28", "2023-01-26"))
})

test_that("live: unemployment is what the BLS first announced", {
  live_cache()
  u <- fred_first_release("UNRATE", from = "2020-02-01", to = "2020-06-01")
  expect_equal(u$value, c(3.5, 4.4, 14.7, 13.3, 11.1))
  expect_equal(format(u$realtime_start),
               c("2020-03-06", "2020-04-03", "2020-05-08", "2020-06-05", "2020-07-02"))
})

test_that("live: first releases match FRED's own", {
  live_cache()
  for (id in c("GDPC1", "CPIAUCSL")) {
    ours <- fred_first_release(id, from = "2010-01-01", to = "2020-12-31")
    theirs <- fred_request("series/observations", series_id = id, output_type = 4,
                           observation_start = "2010-01-01", observation_end = "2020-12-31",
                           realtime_start = "1776-07-04", realtime_end = "9999-12-31")
    theirs <- list_to_df(theirs$observations)
    theirs <- theirs[order(theirs$date), ]
    expect_equal(ours$date, theirs$date)
    expect_equal(ours$value, as.numeric(theirs$value))
    expect_equal(ours$realtime_start, theirs$realtime_start)
  }
})

test_that("live: a panel is the same as asking for each date in turn", {
  live_cache()
  days <- c("2020-01-30", "2020-02-15", "2021-07-29")
  for (units in c("lin", "pca")) {
    panel <- fred_real_time_panel("GDPC1", days, from = "2018-01-01", units = units)
    each <- do.call(rbind, lapply(days, function(d) {
      fred_as_of("GDPC1", d, from = "2018-01-01", units = units)
    }))
    expect_equal(panel$value, each$value)
    expect_equal(panel$vintage_date, each$realtime_start)
  }
})

test_that("live: recession flags match FRED's NBER indicators", {
  live_cache()
  for (id in c("USREC", "USRECD")) {
    r <- fred_series(id, from = "1858-01-01", to = "2026-06-30")
    expect_identical(fred_recession_dates(flag = r$date)$in_recession, r$value == 1)
  }
})

test_that("live: aggregating here or at FRED gives the same", {
  live_cache()
  day <- fred_series("DGS10", from = "2015-01-01", to = "2024-12-31")
  for (by in c("month", "quarter", "year")) {
    for (fun in c("mean", "sum", "last")) {
      ours <- fred_aggregate(day, fun = fun, by = by)
      theirs <- fred_series("DGS10", from = "2015-01-01", to = "2024-12-31",
                            frequency = c(month = "m", quarter = "q", year = "a")[[by]],
                            aggregation = c(mean = "avg", sum = "sum", last = "eop")[[fun]])
      expect_equal(ours$date, theirs$date)
      expect_lte(max(abs(ours$value - theirs$value)), 0.00501)
    }
  }
})

test_that("live: the catalogue agrees with FRED", {
  live_cache()
  ours <- as.data.frame(fred_catalogue())
  theirs <- do.call(rbind, lapply(ours$id, function(id) {
    as.data.frame(fred_info(id))[c("id", "title", "units", "seasonal_adjustment_short",
                                   "frequency_short")]
  }))
  expect_equal(ours$id, theirs$id)
  expect_equal(ours$title, theirs$title)
  expect_equal(ours$units, theirs$units)
  expect_equal(ours$seasonal_adjustment, theirs$seasonal_adjustment_short)
  expect_equal(ours$frequency, theirs$frequency_short)
})

test_that("live: long lists have no repeats and nothing missing", {
  live_cache()
  s <- fred_category_series(106)
  expect_gt(nrow(s), 300L)
  expect_false(anyDuplicated(s$id) > 0L)
  tags <- fred_related_tags("gdp")
  expect_gt(nrow(tags), 3000L)
  expect_false(anyDuplicated(paste(tags$group_id, tags$name)) > 0L)
  # Every group of tags that FRED has is there
  expect_true(all(c("freq", "gen", "geo", "geot", "rls", "seas", "src") %in% tags$group_id))
})

test_that("live: FRED's refusals have the right class", {
  live_cache()
  expect_error(fred_series("NOTASERIES"), "NOTASERIES", class = "fred_error_not_found")
  expect_error(fred_as_of("SP500", "2020-01-30"), class = "fred_error_no_vintage")
  expect_error(fred_series("GDP", frequency = "d"), class = "fred_error_request")
  expect_error(fred_release_series(99999), class = "fred_error_not_found")
  withr::local_envvar(FRED_API_KEY = "00000000000000000000000000000000")
  old <- fred_env$api_key
  fred_env$api_key <- NULL
  on.exit(fred_env$api_key <- old, add = TRUE)
  expect_error(fred_series("GDP", cache = FALSE), class = "fred_error_key")
})
