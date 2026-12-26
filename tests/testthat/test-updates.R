test_that("fred_updates returns expected structure", {
  skip_without_key()

  df <- fred_updates(limit = 5)
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
})

test_that("fred_updates asks for one page at most", {
  asked <- local_fred("series/updates" = list(seriess = list(list(id = "A"))))
  expect_equal(fred_updates(200)$id, "A")
  expect_equal(asked()[[1L]]$limit, "200")
  expect_error(fred_updates(2000), "at most 1000")
})
