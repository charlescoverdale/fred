test_that("an HTTP 400 is reported with FRED's own explanation", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_envvar(FRED_API_KEY = "abcdef1234567890abcdef1234567890")
  httr2::local_mocked_responses(function(req) {
    httr2::response(
      status_code = 400L,
      headers = list(`Content-Type` = "application/json"),
      body = charToRaw(paste0(
        '{"error_code":400,',
        '"error_message":"Bad Request.  The series does not exist."}'
      ))
    )
  })
  expect_error(fred_request("series", series_id = "NOTASERIES"),
               "The series does not exist")
})

test_that("an HTTP error is not reported as a connection failure", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_envvar(FRED_API_KEY = "abcdef1234567890abcdef1234567890")
  httr2::local_mocked_responses(function(req) {
    httr2::response(status_code = 404L)
  })
  err <- tryCatch(fred_request("series", series_id = "GDP"),
                  error = function(e) conditionMessage(e))
  expect_match(err, "HTTP 404")
  expect_no_match(err, "Failed to connect")
})

test_that("requests carry connect and stall timeouts", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_envvar(FRED_API_KEY = "abcdef1234567890abcdef1234567890")
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response(
      status_code = 200L,
      headers = list(`Content-Type` = "application/json"),
      body = charToRaw("{}")
    )
  })
  fred_request("series", series_id = "GDP")
  expect_equal(seen$options$connecttimeout, 20L)
  expect_equal(seen$options$low_speed_limit, 1L)
  expect_equal(seen$options$low_speed_time, 60L)
})

test_that("a stalled transfer surfaces as the informative connection error", {
  skip_if_not(utils::packageVersion("httr2") >= "1.1.0")
  withr::local_envvar(FRED_API_KEY = "abcdef1234567890abcdef1234567890")
  httr2::local_mocked_responses(function(req) {
    stop("Timeout was reached: Operation too slow.")
  })
  expect_error(fred_request("series", series_id = "GDP"),
               "Failed to connect to the FRED API")
})

test_that("each kind of failure has its own class", {
  failure <- function(answer) {
    local_fred("series" = answer)
    tryCatch(fred_request("series", series_id = "GDP"), fred_error = function(e) class(e)[1L])
  }
  expect_equal(failure("The series does not exist."), "fred_error_not_found")
  expect_equal(failure("The value for variable api_key is not registered."), "fred_error_key")
  expect_equal(failure("Variable limit is not between 1 and 1000."), "fred_error_request")
  expect_equal(failure(404L), "fred_error_not_found")
  expect_equal(failure(429L), "fred_error_rate_limit")
  expect_equal(failure(500L), "fred_error_upstream")
  expect_equal(failure(503L), "fred_error_upstream")
})

test_that("a passing fault is tried again, a refusal is not", {
  seen <- NULL
  local_fred("series" = list())
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(200L, body = list())
  })
  fred_request("series", series_id = "GDP")
  again <- function(status) seen$policies$retry_is_transient(httr2::response(status))
  expect_true(all(vapply(c(429L, 500L, 502L, 503L, 504L), again, logical(1L))))
  expect_false(any(vapply(c(200L, 400L, 403L, 404L), again, logical(1L))))
  expect_equal(seen$policies$retry_max_tries, 4L)
  # Too many requests: wait for as long as FRED says, or most of a minute in all
  expect_equal(seen$policies$retry_after(httr2::response(429L, headers = "Retry-After: 7")), 7)
  expect_equal(seen$policies$retry_after(httr2::response(429L)), 20)
  expect_equal(seen$policies$retry_after(httr2::response(503L)), NA)
})

test_that("a reply that is empty or not JSON is an error, not an empty result", {
  local_fred("series" = list())
  for (body in c("", "<html>Maintenance</html>")) {
    httr2::local_mocked_responses(function(req) httr2::response(200L, body = charToRaw(body)))
    expect_error(fred_request("series", series_id = "GDP"), "could not be read",
                 class = "fred_error_upstream")
  }
})

test_that("the API key does not show in a connection error", {
  withr::local_envvar(FRED_API_KEY = fake_key)
  httr2::local_mocked_responses(function(req) stop("cannot open ", req$url))
  err <- tryCatch(fred_request("series", series_id = "GDP"), error = identity)
  expect_s3_class(err, "fred_error_network")
  expect_no_match(conditionMessage(err), fake_key, fixed = TRUE)
  expect_match(conditionMessage(err), "<key>", fixed = TRUE)
})

test_that("parameters are named, and the package's own are left alone", {
  local_fred("series" = list(ok = TRUE))
  expect_error(fred_request("series", "GDP"), "must be named")
  expect_error(fred_request("series", api_key = "x"), "set by the package")
  expect_error(fred_request(""), "single character string")
  asked <- local_fred("series/observations" = list(ok = TRUE))
  fred_request("series/observations", observation_start = as.Date("2020-01-31"), units = NULL)
  expect_equal(asked()[[1L]]$observation_start, "2020-01-31")
  expect_false("units" %in% names(asked()[[1L]]))
})

test_that("a long list is read to its end, each entry once", {
  n <- 2345L
  items <- lapply(seq_len(n), function(i) list(id = i, name = paste("Release", i)))
  asked <- local_fred("releases" = function(q) fred_page(items, q, "releases"))
  all <- fred_fetch_all("releases", "releases", order_by = "release_id")
  expect_equal(vapply(all, `[[`, 1L, "id"), seq_len(n))
  expect_equal(attr(all, "count"), n)
  expect_length(asked(), 3L)
  for (limit in c(1L, 999L, 1000L, 1001L, 2000L, 2345L, 5000L)) {
    some <- fred_fetch_all("releases", "releases", limit = limit)
    expect_equal(vapply(some, `[[`, 1L, "id"), seq_len(min(limit, n)))
  }
})

test_that("a list that shifts between pages loses and repeats nothing", {
  # FRED's servers disagree by a few entries, so the second page can start a
  # little before or after the first ended
  items <- lapply(seq_len(2500L), function(i) list(name = sprintf("tag %04d", i), group_id = "gen"))
  for (shift in c(-7L, 7L, 40L)) {
    page <- 0L
    local_fred("tags" = function(q) {
      page <<- page + 1L
      if (page > 1L) q$offset <- as.integer(q$offset) + shift
      # FRED's count of tags is higher than the number it lists
      out <- fred_page(items, q, "tags")
      out$count <- 2550L
      out
    })
    got <- fred_fetch_all("tags", "tags")
    expect_equal(vapply(got, `[[`, "", "name"), vapply(items, `[[`, "", "name"))
  }
  page <- 0L
  local_fred("tags" = function(q) {
    page <<- page + 1L
    if (page > 1L) q$offset <- as.integer(q$offset) + 60L
    fred_page(items, q, "tags")
  })
  expect_error(fred_fetch_all("tags", "tags"), "part may be missing")
})

test_that("records keep their types, and an empty list its columns", {
  one <- list_to_df(list(
    list(id = "A", popularity = 9L, press_release = TRUE, date = "2024-01-31",
         last_updated = "2026-07-01 07:57:12-05", notes = NULL),
    list(id = "B", popularity = 10L, press_release = FALSE, date = "2024-02-29",
         last_updated = "2026-12-23 07:57:12-06", notes = "x")
  ))
  expect_type(one$popularity, "integer")
  expect_type(one$press_release, "logical")
  expect_s3_class(one$date, "Date")
  expect_equal(format(one$last_updated, tz = "UTC"),
               c("2026-07-01 12:57:12", "2026-12-23 13:57:12"))
  expect_equal(one$notes, c(NA, "x"))
  none <- list_to_df(list(), fred_cols$series)
  expect_equal(nrow(none), 0L)
  expect_true(all(c("id", "title", "last_updated") %in% names(none)))
})

test_that("a wait of an hour is reported, not slept through", {
  sent <- NULL
  httr2::local_mocked_responses(function(req) {
    sent <<- req
    httr2::response(200L, body = charToRaw("{}"))
  })
  fred_perform(httr2::request("https://fred.stlouisfed.org/x"), "FRED")
  worth <- sent$policies$retry_is_transient
  busy <- function(...) httr2::response(503L, headers = list(...))
  expect_true(worth(busy()))
  expect_true(worth(busy(`Retry-After` = "5")))
  expect_false(worth(busy(`Retry-After` = "3600")))
})
