test_that("fred_search validates inputs", {
  expect_error(fred_search(123), "non-empty character")
  expect_error(fred_search(""), "non-empty character")
  expect_error(fred_search("gdp", type = "bad"), "must be one of")
})

test_that("fred_search returns expected structure", {
  skip_without_key()

  df <- fred_search("gross domestic product", limit = 5)
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
  expect_true("id" %in% names(df))
  expect_true("title" %in% names(df))
})

test_that("fred_search respects limit", {
  skip_without_key()

  df <- fred_search("unemployment", limit = 3)
  expect_true(nrow(df) <= 3)
})

test_that("a search says how many matches it left out", {
  hits <- lapply(seq_len(1200L), function(i) list(id = paste0("S", i), popularity = i))
  local_fred("series/search" = function(q) fred_page(hits, q, "seriess"))
  expect_message(x <- fred_search("rate", limit = 1100), "1100 of 1200")
  expect_equal(x$id, paste0("S", 1:1100))
  expect_no_message(y <- fred_search("rate", limit = Inf))
  expect_equal(nrow(y), 1200L)
})

test_that("a search with no match has the usual columns", {
  local_fred("series/search" = list(count = 0L, seriess = list()))
  expect_message(x <- fred_search("zzzz"), "No series found")
  expect_equal(nrow(x), 0L)
  expect_true(all(c("id", "title", "popularity") %in% names(x)))
})

test_that("a filter needs its value", {
  expect_error(fred_search("gdp", filter_variable = "frequency"), "go together")
  expect_error(fred_search("gdp", filter_variable = "colour", filter_value = "red"), "must be one of")
})
