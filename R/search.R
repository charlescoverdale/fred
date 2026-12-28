#' Search FRED for a series
#'
#' Looks for words in the titles, units, frequencies, tags and notes of FRED's
#' series, and returns a table of the matches. The IDs in its `id` column are
#' what [fred_series()] wants.
#'
#' FRED gives at most 5,000 matches for one search. A message says when there are
#' more matches than were returned. To narrow a search, use `filter_variable` or
#' `tag_names`.
#'
#' @param query Words to look for, such as `"unemployment rate"`.
#' @param type `"full_text"` (the default) searches for words. `"series_id"`
#'   searches the IDs, and takes `*` for any characters: `"GDP*"`.
#' @param limit Most matches to return. Default 100. `Inf` for as many as FRED
#'   gives.
#' @param order_by `"search_rank"` (best match first, the default) or
#'   `"popularity"` (most popular first). Or `"series_id"`, `"title"`, `"units"`,
#'   `"frequency"`, `"seasonal_adjustment"`, `"last_updated"` or
#'   `"group_popularity"`, which start from the lowest: `"last_updated"` puts the
#'   longest untouched first.
#' @param filter_variable,filter_value Keep only series of one kind.
#'   `filter_variable` is `"frequency"`, `"units"` or `"seasonal_adjustment"`,
#'   and `filter_value` its value as FRED writes it, capitals included:
#'   `"Monthly"`, `"Percent"`, `"Seasonally Adjusted"`.
#' @param tag_names Keep only series that carry all of these tags, such as
#'   `c("usa", "quarterly")`. A tag that FRED does not have is an error.
#'
#' @return A data frame of class `fred_tbl`, one row for each match, with the
#'   columns of [fred_info()] and `group_popularity`. No rows if nothing matches.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' try({
#'   found <- fred_search("consumer price index", order_by = "popularity")
#'   head(found[, c("id", "title", "frequency")])
#'
#'   # Monthly series only
#'   fred_search("house prices", filter_variable = "frequency",
#'               filter_value = "Monthly", limit = 10)
#'
#'   # IDs that start with GDPC
#'   fred_search("GDPC*", type = "series_id")
#' })
#' }
fred_search <- function(query, type = "full_text", limit = 100L,
                        order_by = "search_rank",
                        filter_variable = NULL, filter_value = NULL,
                        tag_names = NULL) {
  if (missing(query)) query <- NULL
  check_text(query, "query", "{.val unemployment rate}")
  check_choice(type, c("full_text", "series_id"), "type")
  check_choice(order_by, c("search_rank", "series_id", "title", "units",
                           "frequency", "seasonal_adjustment", "last_updated",
                           "popularity", "group_popularity"), "order_by")
  check_limit(limit)
  if (is.null(filter_variable) != is.null(filter_value)) {
    cli::cli_abort("{.arg filter_variable} and {.arg filter_value} go together: give both or neither.")
  }
  if (!is.null(filter_variable)) {
    check_choice(filter_variable, c("frequency", "units", "seasonal_adjustment"),
                 "filter_variable")
    check_text(filter_value, "filter_value", "{.val Monthly}")
  }
  if (!is.null(tag_names)) {
    if (!is.character(tag_names) || !length(tag_names) || anyNA(tag_names) ||
        !all(nzchar(trimws(tag_names)))) {
      cli::cli_abort("{.arg tag_names} must hold one or more tag names, such as {.code c(\"usa\", \"quarterly\")}.")
    }
    tag_names <- paste(trimws(tag_names), collapse = ";")
  }

  items <- fred_fetch_all(
    "series/search", "seriess", search_text = query, search_type = type,
    order_by = order_by, filter_variable = filter_variable,
    filter_value = filter_value, tag_names = tag_names,
    limit = min(limit, fred_search_max), max_offset = fred_search_max - 1000L
  )
  n <- length(items)
  total <- attr(items, "count")
  if (n == 0L) {
    cli::cli_inform(c(
      "No series found for {.val {query}}.",
      "i" = if (!is.null(filter_value)) {
        "Is {.val {filter_value}} what FRED writes for {filter_variable}? It counts capitals, as in {.val Monthly}."
      }
    ))
  } else if (total > n) {
    cli::cli_inform(c(
      "Showing {n} of {total} matches.",
      "i" = if (limit < fred_search_max) {
        "Use {.arg limit} for more."
      } else {
        "FRED gives no more than that. Use {.arg filter_variable} or {.arg tag_names} to narrow the search."
      }
    ))
  }

  new_fred_tbl(list_to_df(items, fred_cols$search), query = list(
    endpoint = "search", search_query = query, search_type = type
  ))
}

# FRED refuses a page that starts after 4000: "Exceeded 5000 maximum searchable
# results"
fred_search_max <- 5000L
