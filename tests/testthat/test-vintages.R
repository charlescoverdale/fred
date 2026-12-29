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

test_that("growth is worked out from the figures of the day it was published", {
  local_archive("GDPC1", gdp_archive)
  g <- fred_first_release("GDPC1", from = "2022-01-01", units = "pca")
  # The rates that the Bureau of Economic Analysis announced on those days
  expect_equal(round(g$value[1:2], 1), c(-1.4, -0.9))
  expect_equal(format(g$realtime_start[1:2]), c("2022-04-28", "2022-07-28"))
  # The second quarter's changed when either quarter's level did
  expect_equal(format(g$realtime_end[1:2]), c("2022-05-25", "2022-08-24"))
})

test_that("each growth rate is the one FRED gives", {
  # Real GDP in the third quarter of 2026, on 28 December 2026
  now <- c(chg = 255.349, ch1 = 550.394, pch = 1.04617, pc1 = 2.28256, pca = 4.25080,
           cch = 1.04073, cca = 4.16294, log = 10.11307)
  for (u in names(now)) {
    before <- if (u %in% c("ch1", "pc1")) 24112.966 else 24408.011
    expect_equal(.growth(24663.36, before, u, 4L), now[[u]], label = u)
  }
  # The 10-year yield less the 2-year, which can be zero or negative: 0.05 to 0,
  # 0 to -0.04 and -0.13 to 0.20
  x <- c(0, -0.04, 0.20)
  p <- c(0.05, 0, -0.13)
  expect_equal(.growth(x, p, "pch", 260L), c(-100, NA, -253.84615))
  expect_equal(.growth(x, p, "cch", 260L), c(NA_real_, NA, NA))
  expect_equal(.growth(x, p, "log", 260L), c(NA, NA, -1.60944))
})

test_that("a growth rate stands until one of its levels changes", {
  h <- data.frame(date = as.Date(c("2020-01-01", "2020-01-01", "2020-04-01", "2020-04-01", "2020-04-01")),
                  value = c(100, 102, NA, 110, 110),
                  realtime_start = as.Date(c("2020-04-30", "2020-09-30", "2020-07-01", "2020-07-30", "2021-02-01")),
                  realtime_end = as.Date(c("2020-09-29", "9999-12-31", "2020-07-29", "2020-12-31", "9999-12-31")))
  g <- .growth_runs(h, "chg", 1L)
  expect_equal(g$value, c(NA, NA, 10, 8, 8))
  # Taken out of the archive for January 2021, and put back
  expect_equal(format(g$realtime_start), c("2020-04-30", "2020-07-01", "2020-07-30", "2020-09-30", "2021-02-01"))
  expect_equal(format(g$realtime_end), c("9999-12-31", "2020-07-29", "2020-09-29", "2020-12-31", "9999-12-31"))
})

test_that("a history read in pieces is the same as one read whole", {
  local_archive("GDPC1", gdp_archive)
  whole <- fred_history("GDPC1", "lin", NULL, NULL, FALSE)
  growth <- fred_history("GDPC1", "pch", NULL, NULL, FALSE)
  expect_equal(whole$value, gdp_archive$value)
  expect_equal(format(whole$realtime_start), gdp_archive$published)
  for (size in c(1L, 2L, 3L, 5L)) {
    local_mocked_bindings(fred_vintage_chunk = size)
    expect_equal(fred_history("GDPC1", "lin", NULL, NULL, FALSE), whole)
    expect_equal(fred_history("GDPC1", "pch", NULL, NULL, FALSE), growth)
  }
})

test_that("a request leaves room for the last day, which FRED counts too", {
  expect_lt(fred_vintage_chunk, 2000L)
  local_archive("GDPC1", gdp_archive, most = 3L)
  local_mocked_bindings(fred_vintage_chunk = 2L)
  expect_equal(nrow(fred_first_release("GDPC1", from = "2022-01-01")), 3L)
})

test_that("first figures from before the archive are called out", {
  local_archive("GDPC1", gdp_archive)
  expect_warning(fred_first_release("GDPC1"), "not known for 1 observation")
  expect_no_warning(fred_first_release("GDPC1", from = "2022-01-01"))

  # FRED put real GDP for 1947 to 1958 in its archive in December 1992, a year
  # after the archive starts. Those are not first figures either.
  local_archive("GDPC1", data.frame(
    date = c("1947-01-01", "1959-01-01", "1991-07-01", "1991-10-01"),
    value = c(1239.5, 2210.2, 4861, 4866.3),
    published = c("1992-12-22", "1991-12-04", "1991-12-04", "1992-01-29"), replaced = NA
  ))
  expect_warning(x <- fred_first_release("GDPC1"), "3 observations.*up to 1991-07-01.*they are given as they")
  expect_equal(format(x$realtime_start[c(1, 4)]), c("1992-12-22", "1992-01-29"))
  expect_warning(fred_first_release("GDPC1", to = "1950-01-01"), "not known for 1 observation")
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
