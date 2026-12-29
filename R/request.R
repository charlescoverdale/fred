# Internal HTTP helpers for fred

fred_base_url <- "https://api.stlouisfed.org/fred/"
fred_user_agent <- "fred R package (https://github.com/charlescoverdale/fred)"

# Statuses that often clear by themselves, so worth another try.
fred_transient <- c(429L, 500L, 502L, 503L, 504L)

#' Ask FRED for anything else
#'
#' FRED's main service has about 30 endpoints: addresses that each answer one
#' kind of question. The other functions in this package cover the ones most
#' people need. `fred_request()` reaches all of them, among them FRED's tags,
#' categories, releases and sources. It returns FRED's reply as a list. FRED's
#' maps and version 2 of its service have other addresses, and are not covered.
#'
#' @section Which endpoint:
#' These are the common ones. The [full
#' list](https://fred.stlouisfed.org/docs/api/fred/) gives every parameter.
#'
#' | To get | `endpoint` | Parameters | Look in |
#' |---|---|---|---|
#' | Every release | `"releases"` | | `$releases` |
#' | The release a series belongs to | `"series/release"` | `series_id` | `$releases` |
#' | The series in a release | `"release/series"` | `release_id` | `$seriess` |
#' | Every source | `"sources"` | | `$sources` |
#' | The releases of a source | `"source/releases"` | `source_id` | `$releases` |
#' | A category | `"category"` | `category_id` | `$categories` |
#' | The categories inside it (0 is the top) | `"category/children"` | `category_id` | `$categories` |
#' | The series in a category | `"category/series"` | `category_id` | `$seriess` |
#' | Tags | `"tags"` | `search_text` | `$tags` |
#' | Tags found together with others | `"related_tags"` | `tag_names` | `$tags` |
#' | The series with some tags | `"tags/series"` | `tag_names` | `$seriess` |
#' | Series updated lately | `"series/updates"` | | `$seriess` |
#' | Every value a series has had | `"series/observations"` | `series_id`, `realtime_start = "1776-07-04"`, `realtime_end = "9999-12-31"` | `$observations` |
#'
#' `$seriess`, with two s's, is FRED's own spelling.
#'
#' @section Turning the reply into a data frame:
#' Each entry is a list, and FRED leaves out fields that are empty. So pick the
#' fields you want by name:
#'
#' ```r
#' releases <- fred_request("releases")$releases
#' data.frame(id = sapply(releases, `[[`, "id"),
#'            name = sapply(releases, `[[`, "name"))
#' ```
#'
#' @section Long lists:
#' FRED sends at most 1,000 entries at a time (100,000 for observations), and
#' `$count` says how many there are. Ask for the next ones with `offset`, in an
#' order that has no ties:
#'
#' ```r
#' first <- fred_request("release/series", release_id = 53, order_by = "series_id")
#' second <- fred_request("release/series", release_id = 53, order_by = "series_id",
#'                        offset = 1000)
#' ```
#'
#' Tags come in order of how many series they have, and many are level. Use
#' `order_by = "name"` to read more than 1,000 of them.
#'
#' @section When FRED says no:
#' A failed request is an error of class `fred_error`, with one more class that
#' says why, for use with [tryCatch()]:
#'
#' * `fred_error_not_found`: no such series, release, category, tag or endpoint
#' * `fred_error_key`: no key, or one that FRED does not accept
#' * `fred_error_request`: anything else FRED will not do, in its own words
#' * `fred_error_rate_limit`: too many requests
#' * `fred_error_upstream`: FRED itself failed
#' * `fred_error_network`: no answer at all
#'
#' A request that fails for a passing reason is tried up to four times.
#'
#' @param endpoint The endpoint, such as `"series/observations"`: what follows
#'   `https://api.stlouisfed.org/fred/` in FRED's documentation.
#' @param ... Parameters by name, each a single value, such as
#'   `series_id = "GDP"`. Several tags go in one string, separated by
#'   semicolons: `tag_names = "usa;quarterly"`. Dates can be `Date` values.
#'   `NULL` leaves a parameter out. The key is added for you.
#'
#' @return FRED's reply, as a list. Nothing is saved in the cache.
#'
#' @family settings
#' @export
#' @examples
#' \donttest{
#' try({
#'   # The release that GDP belongs to
#'   fred_request("series/release", series_id = "GDP")$releases[[1]]$name
#'
#'   # Tags about inflation, as a data frame
#'   tags <- fred_request("tags", search_text = "inflation")$tags
#'   data.frame(name = sapply(tags, `[[`, "name"),
#'              series = sapply(tags, `[[`, "series_count"))
#'
#'   # The top of the category tree
#'   top <- fred_request("category/children", category_id = 0)$categories
#'   data.frame(id = sapply(top, `[[`, "id"), name = sapply(top, `[[`, "name"))
#' })
#' }
fred_request <- function(endpoint, ...) {
  if (missing(endpoint)) endpoint <- NULL
  ok <- is.character(endpoint) && length(endpoint) == 1L && !is.na(endpoint)
  if (ok) endpoint <- gsub("^/+|/+$", "", trimws(endpoint))
  if (!ok || !grepl("^[a-z_]+(/[a-z_]+)*$", endpoint)) {
    cli::cli_abort(c(
      "{.arg endpoint} must be a single character string, such as {.val series/observations}.",
      "i" = "It is what follows {.code https://api.stlouisfed.org/fred/} in FRED's documentation."
    ))
  }
  req <- httr2::request(paste0(fred_base_url, endpoint))
  params <- check_params(list(...))
  key <- api_key()
  req <- httr2::req_url_query(req, api_key = key, file_type = "json", !!!params)
  # FRED allows 120 requests a minute. A burst of 30 and then three every two
  # seconds is never more. (`rate = 2` would let through 240 in the first
  # minute.)
  req <- httr2::req_throttle(req, capacity = 30, fill_time_s = 20)

  resp <- fred_perform(req, "the FRED API", secret = key)
  status <- httr2::resp_status(resp)
  body <- tryCatch(httr2::resp_body_json(resp, check_type = FALSE),
                   error = function(e) NULL)

  if (status >= 400L) fred_stop_status(status, body[["error_message"]], endpoint)
  if (!is.list(body)) {
    cli::cli_abort(
      c("FRED sent a reply that could not be read.",
        "i" = "The FRED API may be down or may have changed. Try again later."),
      class = c("fred_error_upstream", "fred_error"), call = NULL
    )
  }
  body
}


#' Check the parameters of a request, and write them as FRED wants them
#' @noRd
check_params <- function(params, call = parent.frame()) {
  if (length(params) && (is.null(names(params)) || !all(nzchar(names(params))))) {
    cli::cli_abort("Every parameter in {.arg ...} must be named, as in {.code series_id = \"GDP\"}.",
                   call = call)
  }
  own <- intersect(names(params), c("api_key", "file_type"))
  if (length(own)) {
    cli::cli_abort(c(
      "{.arg {own}} {?is/are} set by the package.",
      "i" = "Use {.fn fred_set_key} for the key. Replies are always JSON."
    ), call = call)
  }
  params <- params[!vapply(params, is.null, logical(1L))]
  for (p in names(params)) {
    if (!is.atomic(params[[p]]) || length(params[[p]]) != 1L || is.na(params[[p]])) {
      cli::cli_abort(c(
        "{.arg {p}} must be a single value.",
        "i" = "Put several tags in one string with semicolons, {.val usa;quarterly}, and several dates with commas."
      ), call = call)
    }
  }
  lapply(params, function(p) {
    if (inherits(p, c("Date", "POSIXt"))) return(format(p, "%Y-%m-%d"))
    if (is.logical(p)) return(tolower(p))
    p
  })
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
        "i" = "You may be offline, or the site may be down. Try again later."),
      class = c("fred_error_network", "fred_error"), call = NULL
    )
  })
}


#' Turn an HTTP error from FRED into an R error
#'
#' FRED explains a refusal in the body, for example "Bad Request.  The series
#' does not exist." or "The value for variable api_key is not registered."
#' @noRd
fred_stop_status <- function(status, detail = NULL, endpoint = NULL) {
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
      "x" = if (status == 404L) {
        "It has no endpoint {.val {endpoint}}."
      } else if (length(detail)) {
        "{detail}"
      },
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
#' last one ended, and entries seen twice are dropped. Two pages that do not
#' meet, or a list shorter than FRED says it is, are an error.
#'
#' @param endpoint The API endpoint.
#' @param result_key The name in the reply that holds the results.
#' @param ... Parameters of the request.
#' @param limit Most entries to return.
#' @param page_limit Most entries FRED gives in one page.
#' @param max_offset The last place in the list that a page may start.
#' @return A list of records, with FRED's count of all matches as attribute
#'   `count`.
#' @noRd
fred_fetch_all <- function(endpoint, result_key, ..., limit = Inf,
                           page_limit = 1000L, max_offset = Inf) {
  overlap <- 50L
  items <- list()
  seen <- character(0L)
  offset <- 0
  repeat {
    size <- if (offset == 0) limit else limit - min(offset, length(items) - overlap)
    resp <- fred_request(endpoint, ..., limit = as.integer(min(page_limit, size)),
                         offset = as.integer(offset))
    got <- resp[[result_key]]
    total <- resp[["count"]]
    if (!result_key %in% names(resp) || !is.numeric(total)) {
      cli::cli_abort(
        c("FRED's reply to {.val {endpoint}} is not in the usual form.",
          "i" = "The FRED API may have changed. Please report this at {.url https://github.com/charlescoverdale/fred/issues}."),
        class = c("fred_error_upstream", "fred_error"), call = NULL
      )
    }
    key <- .entry_key(got)
    fresh <- !key %in% seen
    met <- offset == 0 || !all(fresh)
    items <- c(items, got[fresh])
    seen <- c(seen, key[fresh])
    done <- length(items) >= min(limit, total) || offset >= max_offset
    if (!met || (!done && !any(fresh))) {
      cli::cli_abort(
        c("FRED's list changed while it was being read, or part of it is missing.",
          "i" = "Try again in a few minutes."),
        class = c("fred_error_upstream", "fred_error"), call = NULL
      )
    }
    if (done) break
    offset <- min(max(offset + length(got) - overlap, 1), max_offset)
  }

  items <- utils::head(items, min(limit, length(items)))
  attr(items, "count") <- total
  items
}


#' What makes an entry in one of FRED's lists different from the rest
#' @noRd
.entry_key <- function(items) {
  vapply(items, function(x) {
    if (!is.list(x)) return(as.character(x))
    if (!is.null(x$id)) return(as.character(x$id))
    paste(x$date, x$realtime_start)
  }, character(1L))
}


# The columns of each kind of table, and their types. A result has all of them,
# whatever FRED leaves out.
fred_cols <- list(
  info = c(id = "character", realtime_start = "Date", realtime_end = "Date",
           title = "character", observation_start = "Date",
           observation_end = "Date", frequency = "character",
           frequency_short = "character", units = "character",
           units_short = "character", seasonal_adjustment = "character",
           seasonal_adjustment_short = "character", last_updated = "time",
           popularity = "integer", notes = "character"),
  release_date = c(release_id = "integer", date = "Date")
)
# A search has one column more
fred_cols$search <- append(fred_cols$info, c(group_popularity = "integer"), after = 14L)


#' Turn a list of FRED's records into a data frame
#'
#' @param items A list of named lists (parsed JSON records).
#' @param cols The columns and their types, from `fred_cols`.
#' @noRd
list_to_df <- function(items, cols) {
  # FRED leaves out `notes` when there are none, and nothing else
  gone <- setdiff(names(cols), c("notes", unlist(lapply(items, names))))
  if (length(items) && length(gone)) {
    cli::cli_abort(
      c("FRED's reply has no {.field {gone}}.",
        "i" = "The FRED API may have changed. Please report this at {.url https://github.com/charlescoverdale/fred/issues}."),
      class = c("fred_error_upstream", "fred_error"), call = NULL
    )
  }
  out <- lapply(names(cols), function(col) {
    x <- vapply(items, function(i) as.character(i[[col]] %||% NA), character(1L))
    switch(cols[[col]],
      character = x,
      integer = as.integer(x),
      Date = as.Date(x),
      # "2026-12-23 07:57:12-06", which is US Central time
      time = as.POSIXct(sub("([+-][0-9]{2})$", "\\100", x),
                        format = "%Y-%m-%d %H:%M:%S%z", tz = "America/Chicago")
    )
  })
  names(out) <- names(cols)
  as.data.frame(out, stringsAsFactors = FALSE)
}
