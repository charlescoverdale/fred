# fred_series(), fred_info(), fred_search() and fred_release_dates()

test_that("values arrive as numbers and \".\" as missing", {
  local_fred("series/observations" = obs_reply(c("2024-01-01", "2024-01-02", "2024-01-03"),
                                               c("4.05", ".", "-1e-3")))
  x <- fred_series("dgs10")
  expect_equal(as.data.frame(x), data.frame(
    date = as.Date("2024-01-01") + 0:2, series_id = "DGS10", value = c(4.05, NA, -0.001)
  ), ignore_attr = TRUE)
  local_fred("series/observations" = obs_reply("2024-01-01", "4,05"))
  expect_error(fred_series("DGS10"), "not a number", class = "fred_error_upstream")
})

test_that("readable names ask FRED for the right transformation", {
  asked <- local_fred("series/observations" = obs_reply("2024-01-01", "1"))
  codes <- c(level = "lin", raw = "lin", diff = "chg", change = "chg", yoy_diff = "ch1",
             qoq_pct = "pch", mom_pct = "pch", pop_pct = "pch", yoy_pct = "pc1",
             annualised = "pca", qoq_annualised = "pca", log = "log", log_diff = "cch",
             log_diff_annualised = "cca")
  for (name in names(codes)) fred_series("GDP", transform = name, cache = FALSE)
  expect_equal(vapply(asked(), `[[`, "", "units"), unname(codes))
  fred_series("GDP", frequency = "a", aggregation = "eop", from = "2020-1-5", to = as.Date("2021-01-01"))
  expect_equal(utils::tail(asked(), 1L)[[1L]][c("frequency", "aggregation_method",
                                                "observation_start", "observation_end")],
               list(frequency = "a", aggregation_method = "eop",
                    observation_start = "2020-01-05", observation_end = "2021-01-01"))
})

test_that("a message says when the newest period is not over", {
  one <- function(date, value = 1) data.frame(date = as.Date(date), series_id = "X", value = value)
  day <- as.Date("2026-12-29")
  open <- function(date, frequency) {
    said <- FALSE
    withCallingHandlers(say_unfinished(one(date), frequency, "sum", day),
                        message = function(m) { said <<- TRUE; invokeRestart("muffleMessage") })
    said
  }
  expect_true(open("2026-12-01", "m"))
  expect_false(open("2026-11-01", "m"))
  expect_true(open("2026-10-01", "q"))
  expect_false(open("2026-07-01", "q"))
  expect_true(open("2026-07-01", "sa"))
  expect_true(open("2026-01-01", "a"))
  expect_false(open("2025-01-01", "a"))
  # Weeks carry the date of their last day
  expect_true(open("2027-01-01", "w"))
  expect_false(open("2026-12-25", "w"))
  expect_false(open("2026-12-28", "d"))
  expect_message(say_unfinished(one("2026-12-01"), "m", "sum", day), "\"X\".*it is the sum of the data FRED")
  # FRED marks an unfinished year of a monthly series as missing
  expect_no_message(say_unfinished(one("2026-01-01", NA_real_), "a", "avg", day))
  # Projections go on past today: the newest year of GDPPOT is ten years ahead, and whole
  for (f in c("m", "q", "sa", "a")) expect_false(open(c("2026-01-01", "2036-01-01"), f))
  expect_false(open("2026-12-30", "d"))
  expect_false(open("2027-01-08", "w"))
  expect_true(open("2027-01-08", "bw"))
  # One series that goes on past today does not silence another
  both <- rbind(one(c("2026-01-01", "2036-01-01")), transform(one("2026-01-01"), series_id = "Y"))
  expect_message(say_unfinished(both, "a", "avg", day), "period of \"Y\" was")

  this_month <- format(Sys.Date(), "%Y-%m-01")
  local_fred("series/observations" = obs_reply(c("2024-01-01", this_month), c("1", "2")))
  expect_message(fred_series("DGS10", frequency = "m"), "not over: it is the average")
  expect_no_message(fred_series("DGS10"))
})

test_that("a wide table has a column for each series, in the order asked for", {
  local_fred("series/observations" = function(q) {
    switch(q$series_id,
      M = obs_reply(c("2024-01-01", "2024-02-01", "2024-03-01"), c("1", "2", "3")),
      Q = obs_reply("2024-01-01", "10"),
      NONE = obs_reply(character(0L), character(0L)))
  })
  expect_warning(x <- fred_series(c("Q", "NONE", "M"), format = "wide"), "NONE")
  expect_equal(as.data.frame(x), data.frame(
    date = as.Date(c("2024-01-01", "2024-02-01", "2024-03-01")),
    Q = c(10, NA, NA), NONE = NA_real_, M = c(1, 2, 3)
  ), ignore_attr = TRUE)
  # Nothing at all: the same columns, no rows
  expect_warning(long <- fred_series("NONE"), "no observations")
  expect_equal(vapply(long, class, ""), c(date = "Date", series_id = "character", value = "numeric"))
  expect_warning(wide <- fred_series("NONE", format = "wide"), "no observations")
  expect_equal(vapply(wide, class, ""), c(date = "Date", NONE = "numeric"))
  expect_equal(nrow(wide), 0L)
})

test_that("the error names the series that FRED does not have", {
  local_fred("series/observations" = function(q) {
    if (q$series_id == "NOTASERIES") return("The series does not exist.")
    obs_reply("2024-01-01", "1")
  }, "series" = "The series does not exist.")
  expect_error(fred_series(c("GDP", "NOTASERIES")), "NOTASERIES", class = "fred_error_not_found")
  expect_error(fred_info("NOTASERIES"), "NOTASERIES", class = "fred_error_not_found")
})

test_that("a series asked for twice is fetched and returned once", {
  asked <- local_fred("series/observations" = obs_reply("2024-01-01", "1"))
  expect_equal(nrow(fred_series(c("GDP", " gdp ", "GDP"))), 1L)
  expect_length(asked(), 1L)
})

test_that("bad arguments stop before FRED is asked, and are named", {
  asked <- local_fred()
  for (f in list(fred_series, fred_info, fred_vintages, fred_first_release, fred_as_of)) {
    for (bad in list(123, character(0L), NA_character_, "", NULL, factor("GDP"))) {
      expect_error(f(bad), "`series_id` must be")
    }
    expect_error(f(), "`series_id` must be")
  }
  expect_error(fred_info(c("GDP", "UNRATE")), "a single FRED series ID")
  for (bad in list("01/02/2020", "2020-02-30", 2020, NA, c("2020-01-01", "2021-01-01"), "")) {
    expect_error(fred_series("GDP", from = bad), "`from` must be a single date")
    expect_error(fred_series("GDP", to = bad), "`to` must be a single date")
  }
  expect_error(fred_series("GDP", from = "2021-01-01", to = "2020-01-01"), "is after")
  expect_error(fred_series("GDP", units = "percent"), "`units` must be one of")
  expect_error(fred_series("GDP", transform = "growth"), "`transform` must be one of")
  expect_error(fred_series("GDP", units = "pch", transform = "yoy_pct"), "not both")
  expect_error(fred_series("GDP", frequency = "monthly"), "`frequency` must be one of")
  expect_error(fred_series("GDP", aggregation = NULL), "`aggregation` must be one of")
  expect_error(fred_series("GDP", format = "tall"), "`format` must be one of")
  expect_error(fred_series("GDP", cache = "no"), "`cache` must be")
  expect_error(fred_search(), "`query` must be")
  expect_error(fred_search(" "), "`query` must be")
  expect_error(fred_search("gdp", type = "tag"), "`type` must be one of")
  expect_error(fred_search("gdp", order_by = "date"), "`order_by` must be one of")
  for (bad in list(0, 1.5, "ten", NA, NULL)) expect_error(fred_search("gdp", limit = bad), "`limit` must be")
  expect_error(fred_search("gdp", filter_variable = "frequency"), "go together")
  expect_error(fred_search("gdp", filter_variable = "colour", filter_value = "red"), "must be one of")
  expect_error(fred_search("gdp", filter_variable = "units", filter_value = 1), "`filter_value` must be")
  expect_error(fred_search("gdp", tag_names = character(0L)), "`tag_names` must hold")
  expect_error(fred_release_dates(), "`release_id` must be")
  for (bad in list("gdp", 1.5, NA, -1, c(1, 2), NULL)) {
    expect_error(fred_release_dates(bad), "`release_id` must be")
  }
  expect_length(asked(), 0L)
})

test_that("a description has all its columns when FRED leaves out the notes", {
  local_fred("series" = function(q) {
    list(seriess = list(series_record(q$series_id, notes = if (q$series_id == "A") "x")))
  })
  a <- fred_info("A")
  b <- fred_info("B")
  expect_equal(c(a$notes, b$notes), c("x", NA))
  expect_equal(vapply(a, function(x) class(x)[1L], ""), vapply(b, function(x) class(x)[1L], ""))
  expect_equal(format(a$last_updated, tz = "UTC"), "2026-12-23 13:57:12")
  expect_equal(a$observation_start, as.Date("1947-01-01"))
  # A field that is gone from the whole reply is not the same as an empty one
  local_fred("series" = list(seriess = list(series_record("A")[-9])))
  expect_error(fred_info("A"), "no units", class = "fred_error_upstream")
})

test_that("a search says how many matches it left out, and why there are none", {
  hits <- lapply(seq_len(6000L), function(i) list(id = paste0("S", i)))
  local_mocked_bindings(list_to_df = function(items, cols) data.frame(id = vapply(items, `[[`, "", "id")))
  asked <- local_fred("series/search" = function(q) {
    # As FRED does, however small the page
    if (as.integer(q$offset) > 4000L) return("Exceeded 5000 maximum searchable results")
    fred_page(hits, q, "seriess")
  })
  expect_message(x <- fred_search("rate"), "Showing 100 of 6000")
  expect_equal(nrow(x), 100L)
  expect_message(x <- fred_search("rate", limit = Inf), "Showing 5000 of 6000.*narrow")
  expect_equal(x$id, paste0("S", 1:5000))
  expect_equal(quiet(fred_search("rate", limit = 4900))$id, paste0("S", 1:4900))
  quiet(fred_search("rate", tag_names = c("usa", "gdp"), limit = 6000))
  expect_equal(utils::tail(asked(), 1L)[[1L]]$tag_names, "usa;gdp")
})

test_that("a search with no match has the usual columns", {
  hit <- list(series_record("A", group_popularity = 3L))
  local_fred("series/search" = function(q) fred_page(if (q$search_text == "a") hit, q, "seriess"))
  one <- fred_search("a")
  expect_message(none <- fred_search("b"), "No series found")
  expect_equal(nrow(none), 0L)
  expect_equal(lapply(none, class), lapply(one, class))
  expect_message(fred_search("b", filter_variable = "frequency", filter_value = "monthly"), "capitals")
})

test_that("a release that does not exist is an error, one without dates is not", {
  local_fred("release/dates" = function(q) {
    dates <- if (q$release_id == "53") list(list(release_id = 53L, date = "2020-01-30"))
    fred_page(dates, q, "release_dates")
  }, "release" = function(q) if (q$release_id == "9") list(releases = list()) else "The release does not exist.")
  expect_equal(as.data.frame(fred_release_dates("53")),
               data.frame(release_id = 53L, date = as.Date("2020-01-30")), ignore_attr = TRUE)
  expect_equal(lapply(fred_release_dates(9), class), list(release_id = "integer", date = "Date"))
  expect_error(fred_release_dates(99999), class = "fred_error_not_found")
})
