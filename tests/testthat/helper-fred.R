# A stand-in for FRED, so that the package can be tested without a key or a
# connection, and on FRED's bad days.

quiet <- function(expr) suppressMessages(suppressWarnings(expr))

fake_key <- "abcdef1234567890abcdef1234567890"

# `...`: for each endpoint, what FRED sends: a list (as JSON), a status code, a
# string (FRED's reason for an HTTP 400), or a function of the query that gives
# one of those. Returns a function that gives the queries made so far.
local_fred <- function(..., env = parent.frame()) {
  answers <- list(...)
  asked <- list()
  withr::local_envvar(FRED_API_KEY = fake_key, .local_envir = env)
  local_mocked_bindings(fred_env = new.env(), .env = env)
  withr::local_options(fred.cache_dir = withr::local_tempdir(.local_envir = env),
                       .local_envir = env)
  httr2::local_mocked_responses(function(req) {
    url <- httr2::url_parse(req$url)
    endpoint <- sub("^/fred/", "", url$path)
    asked[[length(asked) + 1L]] <<- c(list(endpoint = endpoint), url$query)
    x <- answers[[endpoint]]
    if (is.function(x)) x <- x(url$query)
    if (is.null(x)) stop("the test does not say what ", endpoint, " sends")
    if (is.numeric(x)) return(httr2::response(as.integer(x), url = req$url))
    if (is.character(x)) {
      return(httr2::response_json(400L, url = req$url, body = list(
        error_code = 400L, error_message = paste0("Bad Request.  ", x)
      )))
    }
    httr2::response_json(200L, url = req$url, body = x)
  }, env = env)
  function() asked
}

# FRED's reply for a page of a list
fred_page <- function(items, query, name) {
  limit <- as.integer(query$limit %||% 1000L)
  offset <- as.integer(query$offset %||% 0L)
  keep <- seq_along(items) > offset & seq_along(items) <= offset + limit
  c(list(count = length(items), offset = offset, limit = limit),
    stats::setNames(list(items[keep]), name))
}

# A small archive, with the rules FRED's own follows. `archive` has a row for
# each value: `date`, `value`, and the days on which it was `published` and
# `replaced` (`NA` if it still stands).
archive_endpoints <- function(id, archive) {
  forever <- as.Date("9999-12-31")
  start <- as.Date(archive$published)
  end <- as.Date(archive$replaced) - 1
  end[is.na(end)] <- forever
  days <- sort(unique(start))
  text <- function(x) ifelse(is.na(x), ".", format(x, trim = TRUE, digits = 15))

  observations <- function(q) {
    if (!identical(q$series_id, id)) return("The series does not exist.")
    type <- q$output_type %||% "1"
    in_range <- archive$date >= (q$observation_start %||% "0000-00-00") &
      archive$date <= (q$observation_end %||% "9999-99-99")
    dates <- sort(unique(archive$date[in_range]))
    standing <- function(day) {
      vapply(dates, function(d) {
        k <- which(archive$date == d & start <= day & end >= day)
        if (length(k)) text(archive$value[k]) else NA_character_
      }, character(1L))
    }

    from <- as.Date(q$realtime_start %||% "2026-12-01")
    to <- as.Date(q$realtime_end %||% "2026-12-01")
    if (from != to && !identical(q$units, "lin") && type != "2") {
      return("Units must be lin for more than one vintage.")
    }
    wanted <- days[days >= from & days <= to]

    if (type == "2") {
      # As FRED does: a column for the last day asked for, vintage or not
      if (to < as.Date("9999-12-31")) wanted <- unique(c(wanted, to))
      obs <- lapply(dates, function(d) {
        cells <- vapply(wanted, function(day) {
          standing(day)[match(d, dates)]
        }, character(1L))
        names(cells) <- paste0(id, "_", format(as.Date(wanted), "%Y%m%d"))
        c(list(date = d), as.list(cells[!is.na(cells)]))
      })
      obs <- obs[lengths(obs) > 1L]
    } else if (from == to) {
      v <- standing(from)
      obs <- lapply(which(!is.na(v)), function(i) {
        list(realtime_start = format(from), realtime_end = format(to),
             date = dates[i], value = v[i])
      })
    } else {
      k <- which(in_range & end >= from & start <= to)
      k <- k[order(archive$date[k], start[k])]
      obs <- lapply(k, function(i) {
        list(realtime_start = format(max(start[i], from)),
             realtime_end = format(min(end[i], to)),
             date = archive$date[i], value = text(archive$value[i]))
      })
    }
    fred_page(obs, q, "observations")
  }
  list(
    "series/observations" = observations,
    "series/vintagedates" = function(q) {
      if (!identical(q$series_id, id)) return("The series does not exist.")
      fred_page(as.list(format(days)), q, "vintage_dates")
    }
  )
}

# What FRED sends for the observations of a series
obs_reply <- function(date, value) {
  list(count = length(date), observations = Map(function(d, v) {
    list(realtime_start = "2026-12-26", realtime_end = "2026-12-26", date = d, value = v)
  }, date, value, USE.NAMES = FALSE))
}

# An entry in FRED's lists of series
series_record <- function(id, ...) {
  utils::modifyList(list(
    id = id, realtime_start = "2026-12-28", realtime_end = "2026-12-28", title = paste("Series", id),
    observation_start = "1947-01-01", observation_end = "2026-07-01", frequency = "Quarterly",
    frequency_short = "Q", units = "Billions of Dollars", units_short = "Bil. of $",
    seasonal_adjustment = "Seasonally Adjusted Annual Rate", seasonal_adjustment_short = "SAAR",
    last_updated = "2026-12-23 07:57:12-06", popularity = 90L, notes = "Some notes"
  ), list(...))
}

local_archive <- function(id, archive, env = parent.frame()) {
  do.call(local_fred, c(archive_endpoints(id, archive), list(env = env)))
}

# Two quarters of real GDP as the Bureau of Economic Analysis published them in
# 2022, in billions of 2012 dollars, with a missing value and a later rebasing
# made up.
gdp_archive <- data.frame(
  date = c("2021-10-01", "2022-01-01", "2022-01-01", "2022-01-01", "2022-01-01",
           "2022-04-01", "2022-04-01", "2022-04-01", "2022-07-01", "2022-07-01"),
  value = c(19806.290, 19735.895, 19731.119, 19727.918, 19924.088,
            19681.682, 19699.465, 19895.271, NA, 20021.721),
  published = c("2022-01-27", "2022-04-28", "2022-05-26", "2022-06-29", "2022-09-29",
                "2022-07-28", "2022-08-25", "2022-09-29", "2022-09-29", "2022-10-27"),
  replaced = c(NA, "2022-05-26", "2022-06-29", "2022-09-29", NA,
               "2022-08-25", "2022-09-29", NA, "2022-10-27", NA)
)
