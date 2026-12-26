test_that("fred_releases returns expected structure", {
  skip_without_key()

  df <- fred_releases()
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
  expect_true("id" %in% names(df))
  expect_true("name" %in% names(df))
})

test_that("fred_release_series returns expected structure", {
  skip_without_key()

  df <- fred_release_series(53)
  expect_s3_class(df, "data.frame")
  expect_true("id" %in% names(df))
})

test_that("fred_release_dates returns expected structure", {
  skip_without_key()

  df <- fred_release_dates(53)
  expect_s3_class(df, "data.frame")
  expect_true(nrow(df) > 0)
})

test_that("a release, source or category that is not there is an error, an empty one is not", {
  none <- function(name) stats::setNames(list(0L, list()), c("count", name))
  for (exists in c(TRUE, FALSE)) {
    local_fred(
      "release/series" = none("seriess"), "release/dates" = none("release_dates"),
      "source/releases" = none("releases"), "category/series" = none("seriess"),
      "release" = if (exists) list(releases = list()) else "The release does not exist.",
      "source" = if (exists) list(sources = list()) else "The source does not exist.",
      "category" = if (exists) list(categories = list()) else "The category does not exist."
    )
    for (f in list(fred_release_series, fred_release_dates, fred_source_releases,
                   fred_category_series)) {
      if (exists) {
        expect_equal(nrow(f(1)), 0L)
      } else {
        expect_error(f(1), class = "fred_error_not_found")
      }
    }
  }
})

test_that("identifiers must be whole numbers", {
  for (bad in list("abc", 1.5, NA, -1, c(1, 2), NULL)) {
    expect_error(fred_release_series(bad), "single whole number")
    expect_error(fred_category(bad), "single whole number")
    expect_error(fred_source_releases(bad), "single whole number")
  }
})
