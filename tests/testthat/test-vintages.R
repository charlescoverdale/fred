test_that("vintage helpers validate inputs", {
  expect_error(fred_as_of(123, "2020-01-01"), "non-empty character")
  expect_error(fred_as_of("GDP", c("2020-01-01", "2020-02-01")),
               "single date")
  expect_error(fred_first_release(123), "non-empty character")
  expect_error(fred_all_vintages(123), "non-empty character")
  expect_error(fred_real_time_panel(123, vintages = "2020-01-01"),
               "non-empty character")
  expect_error(fred_real_time_panel("GDP", vintages = character(0L)),
               "at least one date")
})

test_that("fred_cache_key is backwards compatible for default args", {
  k_old <- fred_cache_key("GDP", "lin", "avg", NULL, NULL, NULL)
  expect_equal(k_old, "obs_GDP_lin_avg")
})

test_that("fred_cache_key appends realtime suffix only when needed", {
  k_default <- fred_cache_key("GDP", "lin", "avg", NULL, NULL, NULL)
  k_rt <- fred_cache_key("GDP", "lin", "avg", NULL, NULL, NULL,
                         realtime_start = "2020-01-01",
                         realtime_end = "2020-01-01")
  expect_false(identical(k_default, k_rt))
  expect_match(k_rt, "_rt2020-01-01-2020-01-01")
})

test_that("fred_cache_key appends output_type suffix", {
  k <- fred_cache_key("GDP", "lin", "avg", NULL, NULL, NULL, output_type = 4)
  expect_match(k, "_ot4$")
})

test_that("fred_cache_key appends vintage_dates suffix", {
  key <- function(dates) {
    fred_cache_key("GDP", "lin", "avg", NULL, NULL, NULL, vintage_dates = dates)
  }
  expect_match(key("2020-01-01,2020-04-01,2020-07-01"), "_vd3-[0-9a-f]{32}$")
  # The middle dates count too: two lists with the same ends once shared a file
  expect_false(key("2020-01-01,2020-04-01,2020-07-01") ==
                 key("2020-01-01,2020-05-01,2020-07-01"))
  expect_equal(key("2020-01-01,2020-04-01,2020-07-01"),
               key(as.Date(c("2020-01-01", "2020-04-01", "2020-07-01"))))
})

test_that("each vintage function reads the archive as published", {
  local_archive("GDPC1", gdp_archive)

  first <- quiet(fred_first_release("GDPC1", from = "2022-01-01"))
  expect_equal(format(first$date), c("2022-01-01", "2022-04-01", "2022-07-01"))
  # The first number, not the "missing" that stood before it
  expect_equal(first$value, c(19735.895, 19681.682, 20021.721))
  expect_equal(format(first$realtime_start), c("2022-04-28", "2022-07-28", "2022-10-27"))
  expect_equal(format(first$realtime_end), c("2022-05-25", "2022-08-24", "9999-12-31"))

  all <- fred_all_vintages("GDPC1")
  expect_equal(nrow(all), nrow(gdp_archive))
  expect_equal(all$value, gdp_archive$value)
  expect_equal(format(all$realtime_start), gdp_archive$published)

  # Between two releases, the earlier one stands
  june <- fred_as_of("GDPC1", "2022-06-15")
  expect_equal(june$value, c(19806.290, 19731.119))
  expect_equal(unique(format(june$realtime_start)), "2022-06-15")
  expect_equal(format(fred_vintages("GDPC1")$vintage_date), sort(unique(gdp_archive$published)))
})

test_that("a panel is one complete snapshot for each date, labelled with it", {
  local_archive("GDPC1", gdp_archive)
  days <- c("2022-08-01", "2022-05-01", "2022-06-15", "2022-05-01", "2022-12-01")
  panel <- fred_real_time_panel("GDPC1", days)
  one_by_one <- do.call(rbind, lapply(sort(unique(days)), function(d) {
    as.data.frame(fred_as_of("GDPC1", d))
  }))
  expect_equal(panel$date, one_by_one$date)
  expect_equal(panel$value, one_by_one$value)
  expect_equal(panel$vintage_date, one_by_one$realtime_start)
  expect_equal(as.vector(table(panel$vintage_date)), c(2L, 2L, 3L, 4L))
})

test_that("a history read in pieces is the same as one read whole", {
  local_archive("GDPC1", gdp_archive)
  whole <- fred_all_vintages("GDPC1")
  plain <- function(x) data.frame(x[["date"]], x[["value"]], x[["realtime_start"]], x[["realtime_end"]])
  for (size in c(1L, 2L, 3L, 5L)) {
    local_mocked_bindings(fred_vintage_chunk = list(levels = size, other = size))
    expect_equal(plain(fred_all_vintages("GDPC1", cache = FALSE)), plain(whole))
    # With other units the history is put together from a column per vintage
    columns <- fred_all_vintages("GDPC1", units = "pch", cache = FALSE)
    expect_equal(plain(columns), plain(whole))
  }
})

test_that("a value that goes back to what it was is a vintage of its own", {
  vint <- as.Date(c("2020-01-10", "2020-02-10", "2020-03-10"))
  cells <- data.frame(date = as.Date("2019-12-01"), vintage = vint, value = c(1, 2, 1))
  runs <- .vintage_runs(cells, vint, as.Date("9999-12-31"))
  expect_equal(runs$value, c(1, 2, 1))
  expect_equal(format(runs$realtime_end), c("2020-02-09", "2020-03-09", "9999-12-31"))
})

test_that("first releases from before the archive are called out", {
  local_archive("GDPC1", gdp_archive)
  expect_warning(fred_first_release("GDPC1"), "not known for 1 observation")
  expect_no_warning(fred_first_release("GDPC1", from = "2022-01-01"))
})

test_that("frequency is refused where FRED cannot change it", {
  expect_error(fred_first_release("GDPC1", frequency = "a"), "one vintage at a time")
  expect_error(fred_all_vintages("GDPC1", frequency = "a"), "one vintage at a time")
})

test_that("a series without an archive says so", {
  local_fred("series/observations" =
               "The series does not exist in ALFRED but may exist in FRED.")
  expect_error(fred_as_of("SP500", "2020-01-30"), "archive has no copy",
               class = "fred_error_no_vintage")
})

test_that("a panel warns about dates with nothing published", {
  local_archive("GDPC1", gdp_archive)
  expect_warning(p <- fred_real_time_panel("GDPC1", c("2021-01-01", "2022-05-01")),
                 "2021-01-01")
  expect_equal(unique(format(p$vintage_date)), "2022-05-01")
})

test_that("vintage results come from the cache the second time", {
  asked <- local_archive("GDPC1", gdp_archive)
  a <- fred_real_time_panel("GDPC1", c("2022-05-01", "2022-08-01"))
  n <- length(asked())
  expect_equal(fred_real_time_panel("GDPC1", c("2022-05-01", "2022-08-01")), a)
  expect_length(asked(), n)
  fred_real_time_panel("GDPC1", c("2022-05-01", "2022-08-01"), cache = FALSE)
  expect_gt(length(asked()), n)
})

test_that("fred_as_of returns expected structure (live)", {
  skip_without_key()

  df <- fred_as_of("GDP", date = "2020-03-01",
                   from = "2018-01-01", to = "2020-01-01")
  expect_s3_class(df, "fred_tbl")
  expect_true(all(c("date", "series_id", "value",
                    "realtime_start", "realtime_end") %in% names(df)))
})

test_that("fred_first_release returns expected structure (live)", {
  skip_without_key()

  df <- fred_first_release("GDP", from = "2018-01-01", to = "2020-01-01")
  expect_s3_class(df, "fred_tbl")
  expect_true(all(c("date", "series_id", "value",
                    "realtime_start", "realtime_end") %in% names(df)))
})

test_that("fred_real_time_panel returns expected structure (live)", {
  skip_without_key()

  df <- fred_real_time_panel(
    "GDP",
    vintages = c("2020-04-30", "2020-07-31"),
    from = "2018-01-01", to = "2020-04-01"
  )
  expect_s3_class(df, "fred_tbl")
  expect_true(all(c("date", "series_id", "value",
                    "realtime_start", "realtime_end") %in% names(df)))
})
