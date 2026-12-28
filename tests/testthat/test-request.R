# fred_request(), what goes wrong, and long lists

test_that("a reply comes back as a list, and parameters go as FRED wants them", {
  asked <- local_fred("series/observations" = list(ok = 1L))
  expect_equal(fred_request("/series/observations", observation_start = as.Date("2020-01-31"),
                            units = NULL, some_flag = TRUE, limit = 100000),
               list(ok = 1L))
  q <- asked()[[1L]]
  expect_equal(q$observation_start, "2020-01-31")
  expect_equal(q$some_flag, "true")
  expect_equal(q$limit, "100000")
  expect_false("units" %in% names(q))
})

test_that("a request that makes no sense stops before FRED is asked", {
  asked <- local_fred()
  for (bad in list(NULL, "", NA_character_, 3, c("a", "b"), "https://api.stlouisfed.org/fred/series")) {
    expect_error(fred_request(bad), "`endpoint` must be")
  }
  expect_error(fred_request(), "`endpoint` must be")
  expect_error(fred_request("series", "GDP"), "must be named")
  expect_error(fred_request("series", api_key = "x"), "set by the package")
  expect_error(fred_request("related_tags", tag_names = c("usa", "gdp")), "`tag_names` must be a single")
  expect_error(fred_request("series", series_id = NA), "`series_id` must be a single")
  expect_length(asked(), 0L)
})

test_that("each kind of failure has its own class, and FRED's own words", {
  failure <- function(answer) {
    local_fred("series" = answer)
    tryCatch(fred_request("series", series_id = "GDP"), fred_error = identity)
  }
  kinds <- list(
    fred_error_not_found = "The series does not exist.",
    fred_error_key = "The value for variable api_key is not registered.",
    fred_error_request = "Variable limit is not between 1 and 1000.",
    fred_error_not_found = 404L, fred_error_rate_limit = 429L,
    fred_error_upstream = 500L, fred_error_upstream = 503L
  )
  for (i in seq_along(kinds)) {
    e <- failure(kinds[[i]])
    expect_s3_class(e, names(kinds)[i])
    if (is.character(kinds[[i]])) expect_match(conditionMessage(e), kinds[[i]], fixed = TRUE)
  }
  expect_match(conditionMessage(failure(404L)), "no endpoint \"series\"")
})

test_that("a passing fault is tried again, a refusal or a long wait is not", {
  local_fred("series" = list())
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(200L, body = list())
  })
  fred_request("series", series_id = "GDP")
  again <- function(status, ...) {
    seen$policies$retry_is_transient(httr2::response(status, headers = list(...)))
  }
  expect_true(all(vapply(c(429L, 500L, 502L, 503L, 504L), again, logical(1L))))
  expect_false(any(vapply(c(200L, 400L, 403L, 404L), again, logical(1L))))
  expect_true(again(503L, `Retry-After` = "5"))
  expect_false(again(503L, `Retry-After` = "3600"))
  expect_equal(seen$policies$retry_max_tries, 4L)
  # A stalled server must not hang the session
  expect_equal(seen$options$connecttimeout, 20L)
  expect_equal(seen$options$low_speed_time, 60L)
})

test_that("an empty reply, a web page or a changed one is an error, not an empty result", {
  local_fred()
  for (body in c("", "<html>Maintenance</html>")) {
    httr2::local_mocked_responses(function(req) httr2::response(200L, body = charToRaw(body)))
    expect_error(fred_series("GDP"), "could not be read", class = "fred_error_upstream")
    expect_error(fred_info("GDP"), "could not be read", class = "fred_error_upstream")
  }
  httr2::local_mocked_responses(function(req) httr2::response_json(200L, body = list(ok = TRUE)))
  for (f in list(fred_series, fred_info, fred_search, fred_vintages, fred_first_release)) {
    expect_error(f("GDP"), class = "fred_error_upstream")
  }
  expect_error(fred_release_dates(53), class = "fred_error_upstream")
})

test_that("the key is needed, and does not show in an error", {
  local_mocked_bindings(fred_env = new.env())
  withr::local_envvar(FRED_API_KEY = "")
  expect_error(fred_request("series"), "needs an API key", class = "fred_error_key")
  for (bad in list(123, "", " ", NA_character_, c("a", "b"), NULL)) {
    expect_error(fred_set_key(bad), "`key` must be")
  }
  # Stray spaces from pasting do not count, and the session's key comes first
  withr::local_envvar(FRED_API_KEY = "another")
  fred_set_key(paste0("  ", fake_key, "\n"))
  used <- NULL
  httr2::local_mocked_responses(function(req) {
    used <<- httr2::url_parse(req$url)$query$api_key
    stop("cannot open ", req$url)
  })
  e <- tryCatch(fred_request("series", series_id = "GDP"), error = identity)
  expect_equal(used, fake_key)
  expect_s3_class(e, "fred_error_network")
  expect_match(conditionMessage(e), "Failed to connect to the FRED API")
  expect_no_match(paste(format(e), collapse = " "), fake_key, fixed = TRUE)
})

test_that("a long list is read to its end, each entry once", {
  n <- 2345L
  hits <- lapply(seq_len(n), function(i) series_record(paste0("S", i), group_popularity = 1L))
  asked <- local_fred("series/search" = function(q) fred_page(hits, q, "seriess"))
  for (limit in c(1, 1000, 1001, Inf)) {
    x <- quiet(fred_search("rate", limit = limit))
    expect_equal(x$id, paste0("S", seq_len(min(limit, n))))
  }
  expect_length(asked(), 1L + 1L + 2L + 3L)
})

test_that("a list that shifts between pages loses nothing, or is an error", {
  hits <- lapply(seq_len(1500L), function(i) series_record(paste0("S", i), group_popularity = 1L))
  search_with <- function(shift) {
    page <- 0L
    local_fred("series/search" = function(q) {
      page <<- page + 1L
      if (page > 1L) q$offset <- as.integer(q$offset) + shift
      fred_page(hits, q, "seriess")
    })
    fred_search("rate", limit = Inf)
  }
  for (shift in c(-7L, 40L)) {
    expect_equal(search_with(shift)$id, paste0("S", 1:1500))
  }
  expect_error(search_with(60L), "part of it is missing", class = "fred_error_upstream")
  # Fewer than FRED says there are
  local_fred("series/search" = list(count = 5L, seriess = hits[1:3]))
  expect_error(fred_search("rate"), "part of it is missing")
})
