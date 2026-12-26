# Category browsing functions

#' Get a FRED category
#'
#' Returns information about a single category. The FRED category tree starts
#' at category 0 (the root) and branches into 8 top-level categories:
#' Money, Banking & Finance; Population, Employment & Labor Markets; National
#' Accounts; Production & Business Activity; Prices; International Data; U.S.
#' Regional Data; and Academic Data.
#'
#' @param category_id Integer. The category ID. Default `0` (root).
#'
#' @return A data frame with one row: `id`, `name` and `parent_id`. The root is
#'   its own parent.
#'
#' @family categories
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Root category
#'   fred_category()
#'
#'   # National Accounts (category 32992)
#'   fred_category(32992)
#' })
#' options(op)
#' }
fred_category <- function(category_id = 0L) {
  category_id <- check_id(category_id, "category_id")
  resp <- fred_request("category", category_id = category_id)
  new_fred_tbl(list_to_df(resp[["categories"]], fred_cols$category), query = list(
    endpoint = "category", category_id = category_id
  ))
}


#' List child categories
#'
#' Returns the child categories for a given parent category.
#'
#' @param category_id Integer. The parent category ID. Default `0` (root).
#'
#' @return A data frame of child categories: `id`, `name` and `parent_id`. It
#'   has no rows if the category has no children.
#'
#' @family categories
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Top-level categories
#'   fred_category_children()
#' })
#' options(op)
#' }
fred_category_children <- function(category_id = 0L) {
  category_id <- check_id(category_id, "category_id")
  resp <- fred_request("category/children", category_id = category_id)
  new_fred_tbl(list_to_df(resp[["categories"]], fred_cols$category), query = list(
    endpoint = "category/children", category_id = category_id
  ))
}


#' List series in a category
#'
#' Returns the series that sit directly in a category. Series in its child
#' categories are not included; find those with [fred_category_children()].
#'
#' @param category_id Integer. The category ID.
#' @param limit Maximum number of results to return, in order of series ID.
#'   Default `Inf`: every series, however many pages FRED needs.
#'
#' @return A data frame of series metadata, one row per series, with the
#'   columns of [fred_info()].
#'
#' @family categories
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Series on real GDP and its components (category 106)
#'   fred_category_series(106, limit = 20)
#' })
#' options(op)
#' }
fred_category_series <- function(category_id, limit = Inf) {
  category_id <- check_id(category_id, "category_id")
  items <- fred_fetch_all("category/series", "seriess", category_id = category_id,
                          order_by = "series_id", limit = check_limit(limit))
  # FRED answers an unknown category with an empty list
  if (!length(items)) fred_request("category", category_id = category_id)
  new_fred_tbl(list_to_df(items, fred_cols$series), query = list(
    endpoint = "category/series", category_id = category_id
  ))
}
