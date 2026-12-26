# Recently updated series

#' List recently updated FRED series
#'
#' Returns the series that FRED updated or revised most recently, latest first.
#'
#' @param limit Maximum number of results. Default 100, maximum 1000. FRED's
#'   list changes as it is read, so more than one page would repeat some series
#'   and miss others.
#'
#' @return A data frame of series metadata, with the columns of
#'   [fred_info()]. `last_updated` is a time, US Central.
#'
#' @family series
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_updates()
#' })
#' options(op)
#' }
fred_updates <- function(limit = 100L) {
  limit <- check_limit(limit, max = 1000)
  resp <- fred_request("series/updates", limit = as.integer(limit))
  new_fred_tbl(list_to_df(resp[["seriess"]], fred_cols$series),
               query = list(endpoint = "series/updates"))
}
