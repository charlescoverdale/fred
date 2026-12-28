# fred_as_of(), fred_first_release() and fred_vintages(), against real GDP as the
# Bureau of Economic Analysis published it in 2022 (see helper-fred.R)

test_that("each function reads the archive as published", {
  local_archive("GDPC1", gdp_archive)
  first <- fred_first_release("GDPC1", from = "2022-01-01")
  expect_equal(format(first$date), c("2022-01-01", "2022-04-01", "2022-07-01"))
  # The first number, not the "missing" that stood before it
  expect_equal(first$value, c(19735.895, 19681.682, 20021.721))
  expect_equal(format(first$realtime_start), c("2022-04-28", "2022-07-28", "2022-10-27"))
  expect_equal(format(first$realtime_end), c("2022-05-25", "2022-08-24", "9999-12-31"))

  # Between two releases, the earlier one stands
  june <- fred_as_of("GDPC1", "2022-06-15")
  expect_equal(june$value, c(19806.290, 19731.119))
  expect_equal(unique(format(june$realtime_start)), "2022-06-15")
  expect_equal(format(fred_vintages("GDPC1")$vintage_date), sort(unique(gdp_archive$published)))
})

test_that("a history read in pieces is the same as one read whole", {
  local_archive("GDPC1", gdp_archive)
  whole <- fred_history("GDPC1", "lin", NULL, NULL, FALSE)
  expect_equal(whole$value, gdp_archive$value)
  expect_equal(format(whole$realtime_start), gdp_archive$published)
  for (size in c(1L, 2L, 3L, 5L)) {
    local_mocked_bindings(fred_vintage_chunk = list(levels = size, other = size))
    expect_equal(fred_history("GDPC1", "lin", NULL, NULL, FALSE), whole)
    # With other units the history is put together from a column per vintage
    expect_equal(fred_history("GDPC1", "pch", NULL, NULL, FALSE), whole)
  }
})

test_that("a value that goes back to what it was is a version of its own", {
  days <- as.Date(c("2020-01-10", "2020-02-10", "2020-03-10"))
  cells <- data.frame(date = as.Date("2019-12-01"), vintage = days, value = c(1, 2, 1))
  runs <- .vintage_runs(cells, days, as.Date("9999-12-31"))
  expect_equal(runs$value, c(1, 2, 1))
  expect_equal(format(runs$realtime_end), c("2020-02-09", "2020-03-09", "9999-12-31"))
})

test_that("first figures from before the archive are called out", {
  local_archive("GDPC1", gdp_archive)
  expect_warning(fred_first_release("GDPC1"), "not known for 1 observation")
  expect_no_warning(fred_first_release("GDPC1", from = "2022-01-01"))
})

test_that("nothing for the dates asked for is a warning and an empty table", {
  local_archive("GDPC1", gdp_archive)
  types <- c(date = "Date", series_id = "character", value = "numeric",
             realtime_start = "Date", realtime_end = "Date")
  expect_warning(x <- fred_first_release("GDPC1", from = "2030-01-01"), "no observations")
  expect_equal(vapply(x, class, ""), types)
  expect_warning(x <- fred_as_of("GDPC1", "2022-06-15", from = "2030-01-01"), "no observations")
  expect_equal(vapply(x, class, ""), types)
})

test_that("what cannot be done says so", {
  expect_error(fred_first_release("GDPC1", frequency = "a"), "`frequency` cannot be used here")
  expect_error(fred_as_of("GDPC1"), "`date` is missing")
  expect_error(fred_as_of("GDPC1", c("2020-01-01", "2020-02-01")), "`date` must be a single date")
  local_fred("series/observations" =
               "The series does not exist in ALFRED but may exist in FRED.")
  expect_error(fred_as_of("SP500", "2020-01-30"), "archive has no copy",
               class = "fred_error_no_vintage")
})
