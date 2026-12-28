test_that("recessions last as long as the NBER says", {
  # https://www.nber.org/research/data/us-business-cycle-expansions-and-contractions
  rec <- fred_recession_dates(from = "1945-02-01")
  expect_equal(format(rec$peak), c(
    "1945-02-01", "1948-11-01", "1953-07-01", "1957-08-01", "1960-04-01", "1969-12-01",
    "1973-11-01", "1980-01-01", "1981-07-01", "1990-07-01", "2001-03-01", "2007-12-01",
    "2020-02-01"
  ))
  expect_equal(rec$duration_months, c(8, 11, 10, 8, 10, 11, 16, 6, 16, 8, 8, 18, 2))
  expect_equal(nrow(fred_recession_dates()), 34L)
  expect_equal(nrow(fred_recession_dates(from = "2007-12-01", to = "2020-04-01")), 2L)
})

test_that("days are flagged as FRED's USREC and USRECD flag them", {
  day <- as.Date(c("2007-12-31", "2008-01-01", "2009-06-01", "2009-06-30", "2009-07-01",
                   "2020-02-01", "2020-02-29", "2020-03-01", "2020-04-30", "2020-05-01",
                   "1854-12-01", "1855-01-01", NA))
  expect_equal(fred_recession_dates(flag = day)$in_recession,
               c(FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, TRUE, FALSE, NA))
  expect_warning(early <- fred_recession_dates(flag = c("1850-01-01", "2020-03-01")), "December 1854")
  expect_equal(early$in_recession, c(NA, TRUE))
  expect_equal(nrow(fred_recession_dates(flag = as.Date(character(0L)))), 0L)
})

test_that("dates to look up cannot be mixed with a choice of recessions", {
  # 1991 was in a recession, whatever part of the table is asked for
  expect_error(fred_recession_dates(from = "2000-01-01", flag = "1991-01-01"), "cannot be used with")
  expect_error(fred_recession_dates(flag = 2020), "`flag` must hold dates")
  expect_error(fred_recession_dates(flag = c("2020-01-01", "01/02/2020")), "`flag` must hold dates")
  expect_error(fred_recession_dates(from = 1948), "`from` must be a single date")
})
