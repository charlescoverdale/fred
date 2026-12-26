test_that("fred_related_tags validates inputs", {
  expect_error(fred_related_tags(123), "one or more tag names")
  expect_error(fred_related_tags(character(0L)), "one or more tag names")
})

test_that("fred_tags returns expected structure", {
  skip_without_key()

  df <- fred_tags("inflation")
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
  expect_true("name" %in% names(df))
})

test_that("fred_related_tags returns expected structure", {
  skip_without_key()

  df <- fred_related_tags("gdp")
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
})

test_that("a long list of tags is read by name and returned by number of series", {
  tags <- lapply(seq_len(1500L), function(i) {
    list(name = sprintf("tag %04d", i), group_id = "gen", notes = NULL,
         created = "2012-02-27 10:18:19-06", popularity = 1L, series_count = (i * 7L) %% 100L)
  })
  asked <- local_fred("tags" = function(q) fred_page(tags, q, "tags"),
                      "related_tags" = function(q) fred_page(tags, q, "tags"))
  for (x in list(fred_tags(), fred_related_tags("gdp"))) {
    expect_equal(nrow(x), 1500L)
    expect_false(anyDuplicated(x$name) > 0L)
    expect_false(is.unsorted(-x$series_count))
  }
  expect_equal(unique(vapply(asked(), `[[`, "", "order_by")), "name")
})
