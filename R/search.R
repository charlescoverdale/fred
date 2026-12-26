# Series search functions

#' Search for FRED series
#'
#' Searches the FRED database by keywords or series ID substring. Returns
#' matching series with their metadata, ordered by relevance.
#'
#' @param query Character. Search terms (e.g. `"GDP"`, `"unemployment rate"`).
#' @param type Character. Either `"full_text"` (default) for keyword search
#'   or `"series_id"` for series ID substring matching (supports `*`
#'   wildcards).
#' @param limit Maximum number of results to return. Default 100. `Inf` for
#'   every match, which can be tens of thousands. A message says when there are
#'   more matches than were returned.
#' @param order_by Character. How to order results. One of `"search_rank"`
#'   (default), `"series_id"`, `"title"`, `"units"`, `"frequency"`,
#'   `"seasonal_adjustment"`, `"last_updated"`, `"popularity"`,
#'   `"group_popularity"`.
#' @param filter_variable Character. Optional variable to filter by. One of
#'   `"frequency"`, `"units"`, or `"seasonal_adjustment"`.
#' @param filter_value Character. The value to filter on (e.g. `"Monthly"`,
#'   `"Quarterly"`). Required if `filter_variable` is specified.
#' @param tag_names Character. Optional tag names: only series that carry all
#'   of them are returned. A vector, or one string separated by semicolons
#'   (e.g. `"gdp"`, `c("usa", "quarterly")`, `"usa;quarterly"`).
#'
#' @return A data frame of matching series with columns including `id`,
#'   `title`, `frequency`, `units`, `seasonal_adjustment`, `last_updated` (a
#'   time, US Central), `popularity` (a number from 0 to 100), and `notes`. No
#'   rows if nothing matches.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Keyword search
#'   fred_search("unemployment rate")
#'
#'   # Filter to monthly series only
#'   fred_search("consumer price index", filter_variable = "frequency",
#'               filter_value = "Monthly")
#'
#'   # Search by series ID pattern
#'   fred_search("GDP*", type = "series_id")
#' })
#' options(op)
#' }
fred_search <- function(query, type = "full_text", limit = 100L,
                        order_by = "search_rank",
                        filter_variable = NULL, filter_value = NULL,
                        tag_names = NULL) {
  if (!is.character(query) || length(query) != 1L || is.na(query) ||
      !nzchar(query)) {
    cli::cli_abort("{.arg query} must be a non-empty character string.")
  }
  check_choice(type, c("full_text", "series_id"), "type")
  check_choice(order_by, c("search_rank", "series_id", "title", "units",
                           "frequency", "seasonal_adjustment", "last_updated",
                           "popularity", "group_popularity"), "order_by")
  limit <- check_limit(limit)
  if (is.null(filter_variable) != is.null(filter_value)) {
    cli::cli_abort("{.arg filter_variable} and {.arg filter_value} go together: give both or neither.")
  }
  if (!is.null(filter_variable)) {
    check_choice(filter_variable, c("frequency", "units", "seasonal_adjustment"),
                 "filter_variable")
  }
  if (!is.null(tag_names)) tag_names <- check_tag_names(tag_names)

  items <- fred_fetch_all(
    "series/search", "seriess", search_text = query, search_type = type,
    order_by = order_by, filter_variable = filter_variable,
    filter_value = filter_value, tag_names = tag_names, limit = limit
  )
  total <- attr(items, "count")
  if (length(items) == 0L) {
    cli::cli_inform("No series found for query {.val {query}}.")
  } else if (!is.null(total) && total > length(items)) {
    cli::cli_inform(
      "Showing {length(items)} of {total} matches. Use {.arg limit} for more."
    )
  }

  new_fred_tbl(list_to_df(items, fred_cols$series), query = list(
    endpoint = "search", search_query = query, search_type = type
  ))
}
