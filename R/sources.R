# Source functions

#' List all FRED data sources
#'
#' Returns all data sources that contribute series to FRED. Sources include
#' the Bureau of Labor Statistics, Bureau of Economic Analysis, Federal
#' Reserve Board, U.S. Census Bureau, and over 100 others.
#'
#' @return A data frame of sources with columns including `id`, `name`,
#'   and `link`.
#'
#' @family sources
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_sources()
#' })
#' options(op)
#' }
fred_sources <- function() {
  items <- fred_fetch_all("sources", "sources", order_by = "source_id")
  new_fred_tbl(list_to_df(items, fred_cols$source),
               query = list(endpoint = "sources"))
}


#' List releases from a source
#'
#' Returns all releases published by a given data source.
#'
#' @param source_id Integer. The source ID, as in [fred_sources()].
#'
#' @return A data frame of releases.
#'
#' @family sources
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Bureau of Labor Statistics
#'   fred_source_releases(22)
#' })
#' options(op)
#' }
fred_source_releases <- function(source_id) {
  source_id <- check_id(source_id, "source_id")
  items <- fred_fetch_all("source/releases", "releases", source_id = source_id,
                          order_by = "release_id")
  # FRED answers an unknown source with an empty list
  if (!length(items)) fred_request("source", source_id = source_id)
  new_fred_tbl(list_to_df(items, fred_cols$release), query = list(
    endpoint = "source/releases", source_id = source_id
  ))
}
