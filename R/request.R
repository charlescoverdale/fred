# Internal HTTP helpers for fred

fred_base_url <- "https://api.stlouisfed.org/fred/"
fred_user_agent <- "fred R package (https://github.com/charlescoverdale/fred)"

# Statuses that often clear by themselves, so worth another try.
fred_transient <- c(429L, 500L, 502L, 503L, 504L)

#' Make a raw request to the FRED API
#'
#' Low-level function that sends a request to any FRED API endpoint and
#' returns the parsed JSON as a list. Most users should use the higher-level
#' functions such as [fred_series()] or [fred_search()].
#'
#' A request that FRED refuses, or that never reaches it, is an error of
#' class `fred_error`, with one more class that says why:
#' `fred_error_not_found` (no such series, release, category or tag),
#' `fred_error_key` (no key, or a key FRED does not accept),
#' `fred_error_request` (anything else FRED will not do, in its own words),
#' `fred_error_rate_limit`, `fred_error_upstream` (FRED itself failed) and
#' `fred_error_network` (no answer at all).
#'
#' @param endpoint Character. The API endpoint path (e.g.
#'   `"series/observations"`).
#' @param ... Named parameters passed as query string arguments to the API.
#'   Dates may be `Date` objects. `NULL` parameters are left out.
#'
#' @return A list parsed from the JSON response.
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_request("series", series_id = "GDP")
#' })
#' options(op)
#' }
fred_request <- function(endpoint, ...) {
  if (!is.character(endpoint) || length(endpoint) != 1L || is.na(endpoint) ||
      !nzchar(endpoint)) {
    cli::cli_abort("{.arg endpoint} must be a single character string.")
  }
  params <- list(...)
  if (length(params) && (is.null(names(params)) || !all(nzchar(names(params))))) {
    cli::cli_abort("Every parameter in {.arg ...} must be named.")
  }
  own <- intersect(names(params), c("api_key", "file_type"))
  if (length(own)) {
    cli::cli_abort(c(
      "{.arg {own}} {?is/are} set by the package.",
      "i" = "Use {.fn fred_set_key} for the key. Replies are always JSON."
    ))
  }
  params <- lapply(params, function(p) {
    if (inherits(p, c("Date", "POSIXt"))) format(p, "%Y-%m-%d") else p
  })
  key <- fred_get_key()

  req <- httr2::request(paste0(fred_base_url, endpoint))
  req <- httr2::req_url_query(req, api_key = key, file_type = "json", !!!params)
  # FRED allows 120 requests a minute. A burst of 30 and then three every two
  # seconds is never more. (`rate = 2` would let through 240 in the first
  # minute.)
  req <- httr2::req_throttle(req, capacity = 30, fill_time_s = 20)

  resp <- fred_perform(req, "the FRED API", secret = key)
  status <- httr2::resp_status(resp)
  body <- tryCatch(httr2::resp_body_json(resp, check_type = FALSE),
                   error = function(e) NULL)

  if (status >= 400L) fred_stop_status(status, body[["error_message"]])
  if (!is.list(body)) {
    cli::cli_abort(
      c("FRED sent a reply that could not be read.", "i" = "Try again later."),
      class = c("fred_error_upstream", "fred_error"), call = NULL
    )
  }
  body
}


#' Send a request, trying again after a passing fault
#'
#' HTTP errors come back as responses, for the caller to explain. Without
#' that, a mistyped series ID or a bad key read "check your internet
#' connection".
#'
#' @param req An httr2 request.
#' @param site What to call the site in an error message.
#' @param secret Text to keep out of error messages.
#' @noRd
fred_perform <- function(req, site, secret = NULL) {
  req <- httr2::req_user_agent(req, fred_user_agent)
  req <- httr2::req_retry(
    req,
    max_tries = 4L,
    # httr2 sleeps for as long as the server asks. FRED counts by the minute;
    # a longer wait than that is reported instead.
    is_transient = function(resp) {
      wait <- httr2::resp_retry_after(resp)
      httr2::resp_status(resp) %in% fred_transient && (is.na(wait) || wait <= 60)
    },
    backoff = function(i) getOption("fred.retry_wait", 5),
    # FRED counts requests by the minute, so a refusal for too many of them
    # (from another session with the same key, say) needs a longer wait
    after = function(resp) {
      told <- httr2::resp_retry_after(resp)
      if (!is.na(told)) return(told)
      if (httr2::resp_status(resp) == 429L) 4 * getOption("fred.retry_wait", 5) else NA
    }
  )
  # Give up on a connection that takes over 20 seconds to open, or a transfer
  # that stalls below 1 byte a second for 60 seconds. httr2 sets no limit, so
  # a stalled server hung the session.
  req <- httr2::req_options(
    req,
    connecttimeout = 20L,
    low_speed_limit = 1L,
    low_speed_time = 60L
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)

  tryCatch(httr2::req_perform(req), error = function(e) {
    # httr2 wraps the reason that curl gives
    reason <- conditionMessage(if (inherits(e$parent, "error")) e$parent else e)
    if (!is.null(secret)) reason <- gsub(secret, "<key>", reason, fixed = TRUE)
    cli::cli_abort(
      c("Failed to connect to {site}.",
        "x" = "{reason}",
        "i" = "You may be offline, or the site may be down."),
      class = c("fred_error_network", "fred_error"), call = NULL
    )
  })
}


#' Turn an HTTP error from FRED into an R error
#'
#' FRED explains a refusal in the body, for example "Bad Request.  The series
#' does not exist." or "The value for variable api_key is not registered."
#' @noRd
fred_stop_status <- function(status, detail = NULL) {
  detail <- if (is.character(detail) && length(detail) == 1L) {
    trimws(gsub("\\s+", " ", sub("^Bad Request\\.\\s*", "", detail)))
  }
  if (length(detail) && !nzchar(detail)) detail <- NULL

  if (status == 429L) {
    cli::cli_abort(
      c("FRED API rate limit exceeded.",
        "i" = "The limit is 120 requests a minute. Wait a minute and try again."),
      class = c("fred_error_rate_limit", "fred_error"), call = NULL
    )
  }
  if (status >= 500L) {
    cli::cli_abort(
      c("FRED could not answer (HTTP {status}).",
        "i" = "The fault is at FRED's end. Try again later."),
      class = c("fred_error_upstream", "fred_error"), call = NULL
    )
  }

  kind <- if (length(detail) && grepl("api_key", detail, fixed = TRUE)) {
    "fred_error_key"
  } else if (status == 404L || (length(detail) && grepl("does not exist", detail))) {
    "fred_error_not_found"
  } else {
    "fred_error_request"
  }
  cli::cli_abort(
    c("FRED refused the request (HTTP {status}).",
      "x" = if (length(detail)) "{detail}",
      "i" = if (kind == "fred_error_key") {
        "Set your key with {.fn fred_set_key}, or register for one at {.url https://fredaccount.stlouisfed.org/apikeys}."
      }),
    class = c(kind, "fred_error"), call = NULL, detail = detail
  )
}


#' Fetch a whole list from FRED, page by page
#'
#' FRED answers from several servers whose lists are not quite the same, so an
#' entry can move between one page and the next. Pages read end to end then
#' repeat some entries and miss others. So each page starts a little before the
#' last one ended: entries seen twice are dropped, and two pages that do not
#' meet are an error. FRED's own count is no test of whether a list is
#' complete, because for tags it is too high.
#'
#' @param endpoint Character. The API endpoint path.
#' @param result_key Character. The JSON key that holds the results.
#' @param ... Query parameters. The order asked for must not leave ties.
#' @param limit Most entries to return.
#' @param page_limit Most entries FRED gives in one page.
#' @return A list of records, with FRED's count of all matches as attribute
#'   `count`.
#' @noRd
fred_fetch_all <- function(endpoint, result_key, ..., limit = Inf,
                           page_limit = 1000L) {
  overlap <- 50L
  items <- list()
  seen <- character(0L)
  offset <- 0
  repeat {
    size <- if (offset == 0) limit else limit - length(items) + overlap
    size <- min(page_limit, size)
    resp <- fred_request(endpoint, ..., limit = as.integer(size),
                         offset = as.integer(offset))
    got <- resp[[result_key]]
    total <- resp[["count"]]
    reached <- offset + length(got)
    if (length(got) == 0L) break

    if (offset == 0) {
      items <- got
    } else {
      if (!length(seen)) seen <- .entry_key(items)
      key <- .entry_key(got)
      fresh <- !key %in% seen
      if (all(fresh)) {
        cli::cli_abort(
          c("FRED's list changed while it was being read, and part may be missing.",
            "i" = "Try again."),
          class = c("fred_error_upstream", "fred_error"), call = NULL
        )
      }
      if (!any(fresh)) break
      items <- c(items, got[fresh])
      seen <- c(seen, key[fresh])
    }
    if (length(items) >= limit) break
    if (if (is.null(total)) length(got) < size else reached >= total) break
    offset <- max(reached - overlap, 1)
  }

  items <- utils::head(items, min(limit, length(items)))
  attr(items, "count") <- total
  items
}


#' What makes an entry in one of FRED's lists different from the rest
#' @noRd
.entry_key <- function(items) {
  vapply(items, function(x) {
    if (!is.list(x)) {
      as.character(x)
    } else if (!is.null(x$id)) {
      as.character(x$id)
    } else if (!is.null(x$name)) {
      paste(x$group_id, x$name)
    } else {
      paste(x$date, x$realtime_start)
    }
  }, character(1L))
}


#' The number of results asked for: a whole number of at least one, or `Inf`
#' @noRd
check_limit <- function(limit, max = Inf, call = parent.frame()) {
  if (!is.numeric(limit) || length(limit) != 1L || is.na(limit) || limit < 1 ||
      (is.finite(limit) && limit != round(limit))) {
    cli::cli_abort("{.arg limit} must be a single whole number of at least 1.",
                   call = call)
  }
  if (limit > max) {
    cli::cli_abort("{.arg limit} can be at most {max}.", call = call)
  }
  limit
}


#' The number of a release, source or category
#' @noRd
check_id <- function(id, arg, call = parent.frame()) {
  num <- if (is.character(id) && length(id) == 1L && grepl("^[0-9]+$", id)) {
    as.numeric(id)
  } else {
    id
  }
  if (!is.numeric(num) || length(num) != 1L || is.na(num) || num < 0 ||
      num != round(num) || num > .Machine$integer.max) {
    cli::cli_abort("{.arg {arg}} must be a single whole number, such as {.val {53L}}.",
                   call = call)
  }
  as.integer(num)
}


# Columns FRED always sends, so that an empty result has them too.
fred_cols <- list(
  series = c("id", "realtime_start", "realtime_end", "title",
             "observation_start", "observation_end", "frequency",
             "frequency_short", "units", "units_short", "seasonal_adjustment",
             "seasonal_adjustment_short", "last_updated", "popularity",
             "group_popularity", "notes"),
  release = c("id", "realtime_start", "realtime_end", "name", "press_release",
              "link", "notes"),
  source = c("id", "realtime_start", "realtime_end", "name", "link", "notes"),
  tag = c("name", "group_id", "notes", "created", "popularity", "series_count"),
  category = c("id", "name", "parent_id"),
  date = c("release_id", "date")
)


#' Convert a list of FRED JSON records to a data frame
#'
#' Numbers and TRUE/FALSE keep their type. Dates become `Date`, and the time a
#' series was last updated becomes `POSIXct` in US Central time, as FRED
#' shows it.
#'
#' @param items A list of named lists (parsed JSON records).
#' @param cols Columns to give an empty result.
#' @return A data frame.
#' @noRd
list_to_df <- function(items, cols = character(0L)) {
  if (length(items)) cols <- unique(unlist(lapply(items, names)))
  out <- lapply(cols, function(col) {
    vals <- lapply(items, `[[`, col)
    vals[lengths(vals) == 0L] <- NA
    x <- unlist(vals, use.names = FALSE)
    if (is.null(x)) x <- character(0L)
    if (col %in% c("realtime_start", "realtime_end", "observation_start",
                   "observation_end", "date")) {
      as.Date(as.character(x))
    } else if (col %in% c("last_updated", "created")) {
      # "2026-12-23 07:57:12-06"
      as.POSIXct(sub("([+-][0-9]{2})$", "\\100", as.character(x)),
                 format = "%Y-%m-%d %H:%M:%S%z", tz = "America/Chicago")
    } else if (is.logical(x) && all(is.na(x))) {
      as.character(x)
    } else {
      x
    }
  })
  names(out) <- cols
  if (!length(out)) return(data.frame())
  as.data.frame(out, stringsAsFactors = FALSE, optional = TRUE)
}
