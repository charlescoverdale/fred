# Release functions

#' List all FRED releases
#'
#' Returns all data releases available on FRED. A release is a collection of
#' related series published together (e.g. "Employment Situation", "GDP").
#'
#' @return A data frame of releases with columns including `id`, `name`,
#'   `press_release`, and `link`.
#'
#' @family releases
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_releases()
#' })
#' options(op)
#' }
fred_releases <- function() {
  items <- fred_fetch_all("releases", "releases", order_by = "release_id")
  new_fred_tbl(list_to_df(items, fred_cols$release),
               query = list(endpoint = "releases"))
}


#' List series in a release
#'
#' Returns the series belonging to a given release. Some releases have
#' thousands: Gross Domestic Product (53) has more than 12,000.
#'
#' @param release_id Integer. The release ID, as in [fred_releases()].
#' @param limit Maximum number of results to return, in order of series ID.
#'   Default `Inf`: every series, however many pages FRED needs.
#'
#' @return A data frame of series metadata, one row per series, with the
#'   columns of [fred_info()].
#'
#' @family releases
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # G.19 Consumer Credit release
#'   fred_release_series(14)
#' })
#' options(op)
#' }
fred_release_series <- function(release_id, limit = Inf) {
  release_id <- check_id(release_id, "release_id")
  items <- fred_fetch_all("release/series", "seriess", release_id = release_id,
                          order_by = "series_id", limit = check_limit(limit))
  # FRED answers an unknown release with an empty list
  if (!length(items)) fred_request("release", release_id = release_id)
  new_fred_tbl(list_to_df(items, fred_cols$series), query = list(
    endpoint = "release/series", release_id = release_id
  ))
}


#' Get release dates
#'
#' Returns the past dates on which data for a release were published. Useful
#' for understanding the data calendar and when revisions occurred. Dates still
#' to come are not included.
#'
#' @param release_id Integer. The release ID, as in [fred_releases()].
#'
#' @return A data frame with columns `release_id` and `date` (a `Date`),
#'   earliest first.
#'
#' @family releases
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_release_dates(53)
#' })
#' options(op)
#' }
fred_release_dates <- function(release_id) {
  release_id <- check_id(release_id, "release_id")
  items <- fred_fetch_all("release/dates", "release_dates", release_id = release_id,
                          sort_order = "asc")
  if (!length(items)) fred_request("release", release_id = release_id)
  new_fred_tbl(list_to_df(items, fred_cols$date), query = list(
    endpoint = "release/dates", release_id = release_id
  ))
}
