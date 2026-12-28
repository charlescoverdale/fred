test_that("a saved copy is used for a day, and cache = FALSE replaces it", {
  value <- "1"
  asked <- local_fred("series/observations" = function(q) obs_reply("2024-01-01", value))
  expect_equal(fred_series("GDP")$value, 1)
  value <- "2"
  expect_equal(fred_series("GDP")$value, 1)
  expect_length(asked(), 1L)
  expect_equal(fred_series("GDP", cache = FALSE)$value, 2)
  expect_equal(fred_series("GDP")$value, 2)
  value <- "3"
  withr::local_options(fred.cache_ttl = 0)
  expect_equal(fred_series("GDP")$value, 3)
  for (bad in list(-1, "1 day", NA_real_)) {
    withr::local_options(fred.cache_ttl = bad)
    expect_error(fred_series("GDP"), "non-negative")
  }
})

test_that("when FRED is down an older copy is used, with its date", {
  local_archive("GDPC1", gdp_archive)
  now <- fred_series("GDPC1")
  first <- fred_first_release("GDPC1", from = "2022-01-01")
  Sys.setFileTime(list.files(fred_cache_dir(), full.names = TRUE), as.POSIXct("2026-03-01 09:30"))
  for (reply in list(500L, "<html>Maintenance</html>", NULL)) {
    httr2::local_mocked_responses(function(req) {
      if (is.null(reply)) stop("no internet")
      if (is.numeric(reply)) return(httr2::response(reply))
      httr2::response(200L, body = charToRaw(reply))
    })
    expect_warning(x <- fred_series("GDPC1"), "saved on 2026-03-01 09:30")
    expect_equal(x, now)
    expect_warning(x <- fred_first_release("GDPC1", from = "2022-01-01"), "saved on 2026-03-01")
    expect_equal(x, first)
    # Not if a new copy is asked for, and not if there is none
    expect_error(fred_series("GDPC1", cache = FALSE), class = "fred_error")
    expect_error(fred_series("UNRATE"), class = "fred_error")
  }
  # A refusal is not a site that is down
  local_mocked_bindings(fred_request = function(...) fred_stop_status(400L, "The series does not exist."))
  expect_error(fred_series("GDPC1"), "does not exist")
})

test_that("a damaged saved copy is downloaded again", {
  asked <- local_fred("series/observations" = obs_reply("2024-01-01", "1"))
  fred_series("GDP")
  writeLines("half a file", list.files(fred_cache_dir(), full.names = TRUE))
  expect_equal(fred_series("GDP")$value, 1)
  expect_length(asked(), 2L)
})

test_that("a folder that cannot be written costs a warning, not the data", {
  local_fred("series/observations" = obs_reply("2024-01-01", "1"))
  file <- withr::local_tempfile()
  writeLines("in the way", file)
  withr::local_options(fred.cache_dir = file.path(file, "cache"))
  expect_warning(x <- fred_series("GDP"), "Could not save")
  expect_equal(x$value, 1)
})

test_that("clearing the cache leaves the user's own files alone", {
  dir <- withr::local_tempdir()
  withr::local_options(fred.cache_dir = dir)
  ours <- c("obs_GDP_lin_avg.rds", "fred_md_2026-11_rev.rds", "fred_db_index.rds",
            "historical_fred-md.zip")
  own <- c("thesis.docx", "my_data.rds", "obs_survey.rds", "fred_md_analysis.rds",
           "results/model.csv")
  dir.create(file.path(dir, "results"))
  for (f in c(ours, own)) writeLines("a,b", file.path(dir, f))
  expect_message(clear_cache(), "Deleted 4 saved files.*Left 5 other")
  expect_setequal(list.files(dir, recursive = TRUE), own)
  expect_message(clear_cache(), "No saved files")
  # Before anything has been saved there is no folder
  withr::local_options(fred.cache_dir = file.path(dir, "not", "yet"))
  expect_message(clear_cache(), "No saved files")
})

test_that("the package's own cache folder is emptied whatever the file names", {
  withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir())
  withr::local_options(fred.cache_dir = NULL)
  dir <- tools::R_user_dir("fred", "cache")
  dir.create(dir, recursive = TRUE)
  writeLines("x", file.path(dir, "file_from_an_old_version.rds"))
  expect_message(clear_cache(), "Deleted 1 saved file")
  expect_length(list.files(dir, recursive = TRUE), 0L)
})
