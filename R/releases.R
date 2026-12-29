#' List the dates on which a release came out
#'
#' FRED groups series into releases: Gross Domestic Product is number 53, and
#' the Consumer Price Index number 10. This gives the days on which each came
#' out, as FRED lists them. Dates still to come are not included. A few are not
#' days of publication: for GDP, FRED lists 13 December 2003, a Saturday.
#'
#' To find the number of a release, start from one of its series:
#'
#' ```r
#' fred_request("series/release", series_id = "GDP")$releases[[1]]$id
#' ```
#'
#' @param release_id The number of a release, such as `53`.
#'
#' @return A data frame of class `fred_tbl` with the columns `release_id`
#'   (integer) and `date` (`Date`), earliest first.
#'
#' @family vintages
#' @export
#' @examples
#' \donttest{
#' try({
#'   # When GDP came out
#'   tail(fred_release_dates(53))
#' })
#' }
fred_release_dates <- function(release_id) {
  release_id <- check_release_id(release_id)
  items <- fred_fetch_all("release/dates", "release_dates", release_id = release_id,
                          sort_order = "asc")
  # FRED answers an unknown release with an empty list. This is an error then.
  if (!length(items)) fred_request("release", release_id = release_id)
  new_fred_tbl(list_to_df(items, fred_cols$release_date), query = list(
    endpoint = "release/dates", release_id = release_id
  ))
}
