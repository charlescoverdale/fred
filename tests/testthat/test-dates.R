test_that("fred_recession_dates returns NBER reference frame", {
  rec <- fred_recession_dates()
  expect_s3_class(rec, "fred_tbl")
  expect_true(all(c("peak", "trough", "duration_months") %in% names(rec)))
  expect_s3_class(rec$peak, "Date")
  expect_s3_class(rec$trough, "Date")
  expect_gt(nrow(rec), 30L)
  expect_true(all(rec$trough >= rec$peak))
})

test_that("fred_recession_dates filters by from/to", {
  modern <- fred_recession_dates(from = "1948-01-01")
  expect_true(all(modern$peak >= as.Date("1948-01-01")))
  expect_lt(nrow(modern), nrow(fred_recession_dates()))

  pre <- fred_recession_dates(to = "1900-01-01")
  expect_true(all(pre$trough <= as.Date("1900-01-01")))
})

test_that("fred_recession_dates flag mode flags GFC", {
  dates <- seq(as.Date("2007-01-01"), as.Date("2010-12-01"), by = "month")
  flagged <- fred_recession_dates(flag = dates)
  expect_true(all(c("date", "in_recession") %in% names(flagged)))
  expect_equal(nrow(flagged), length(dates))
  # 2008 should be in recession
  expect_true(flagged$in_recession[flagged$date == as.Date("2008-06-01")])
  # 2007-01 should not
  expect_false(flagged$in_recession[flagged$date == as.Date("2007-01-01")])
})

test_that("fred_recession_dates flag mode flags COVID month", {
  flagged <- fred_recession_dates(flag = as.Date("2020-03-01"))
  expect_true(flagged$in_recession)
})

test_that("fred_fomc_dates returns expected shape", {
  m <- fred_fomc_dates()
  expect_s3_class(m, "fred_tbl")
  expect_true(all(c("date", "type", "sep") %in% names(m)))
  expect_s3_class(m$date, "Date")
  expect_type(m$sep, "logical")
  expect_gt(nrow(m), 50L)
})

test_that("fred_fomc_dates filters by year", {
  yr <- fred_fomc_dates(year = 2022)
  expect_true(all(format(yr$date, "%Y") == "2022"))
  expect_equal(nrow(yr), 8L)  # 2022 had 8 scheduled meetings, no unscheduled
})

test_that("fred_fomc_dates sep_only returns SEP meetings only", {
  sep <- fred_fomc_dates(year = 2024, sep_only = TRUE)
  expect_true(all(sep$sep))
  expect_equal(nrow(sep), 4L)  # SEP meetings happen Mar/Jun/Sep/Dec
})

test_that("fred_fomc_dates filters by from/to", {
  win <- fred_fomc_dates(from = "2020-03-01", to = "2020-03-31")
  # March 2020: regular meeting cancelled, two unscheduled emergencies
  expect_gte(nrow(win), 2L)
  expect_true(any(win$type == "unscheduled"))
})

test_that("fred_fomc_dates handles empty filter", {
  expect_warning(empty <- fred_fomc_dates(year = 2099L), "2099")
  expect_equal(nrow(empty), 0L)
})

test_that("recessions last as long as the NBER says", {
  # https://www.nber.org/research/data/us-business-cycle-expansions-and-contractions
  rec <- fred_recession_dates(from = "1945-02-01")
  expect_equal(format(rec$peak), c(
    "1945-02-01", "1948-11-01", "1953-07-01", "1957-08-01", "1960-04-01", "1969-12-01",
    "1973-11-01", "1980-01-01", "1981-07-01", "1990-07-01", "2001-03-01", "2007-12-01",
    "2020-02-01"
  ))
  expect_equal(rec$duration_months, c(8, 11, 10, 8, 10, 11, 16, 6, 16, 8, 8, 18, 2))
})

test_that("days are flagged as FRED's USREC and USRECD flag them", {
  day <- as.Date(c("2007-12-31", "2008-01-01", "2009-06-01", "2009-06-30", "2009-07-01",
                   "2020-02-01", "2020-02-29", "2020-03-01", "2020-04-30", "2020-05-01"))
  expect_equal(fred_recession_dates(flag = day)$in_recession,
               c(FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE))
})

test_that("the 2027 meetings are those the Fed has announced", {
  m <- fred_fomc_dates(year = 2027)
  expect_equal(format(m$date), c("2027-01-27", "2027-03-17", "2027-04-28", "2027-06-09",
                                 "2027-07-28", "2027-09-15", "2027-10-27", "2027-11-17"))
  expect_equal(m$sep, rep(c(FALSE, TRUE), 4L))
})
