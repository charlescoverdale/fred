# Tag functions

#' List or search FRED tags
#'
#' Returns FRED tags, optionally filtered by a search query. Tags are
#' keywords used to categorise series (e.g. "gdp", "monthly", "usa",
#' "seasonally adjusted").
#'
#' FRED's replies are not quite the same from one call to the next: counts of
#' series move by a fraction of a percent, and a long list can lack a few tags
#' (about 1%) that another call has. Lists of series do not have this problem.
#'
#' @param query Character. Optional search string to filter tags.
#' @param limit Maximum number of results, those with the most series first.
#'   Default `Inf`: every tag FRED sends, or every match for `query`.
#'
#' @return A data frame of tags with columns including `name`,
#'   `group_id`, `notes`, `popularity`, and `series_count`, with the largest
#'   `series_count` first.
#'
#' @family tags
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_tags("inflation")
#'
#'   # The 20 tags with the most series
#'   fred_tags(limit = 20)
#' })
#' options(op)
#' }
fred_tags <- function(query = NULL, limit = Inf) {
  if (!is.null(query) && (!is.character(query) || length(query) != 1L ||
                          is.na(query) || !nzchar(query))) {
    cli::cli_abort("{.arg query} must be a single character string.")
  }
  tags <- fred_tag_list("tags", limit = check_limit(limit), search_text = query)
  new_fred_tbl(tags, query = list(endpoint = "tags", search_query = query))
}


#' Find tags related to a given tag
#'
#' Returns the tags found on the series that carry the tag, or all of the
#' tags, that you name.
#'
#' @param tag_names Character. One or more tag names, as a vector or separated
#'   by semicolons (e.g. `"gdp"`, `c("usa", "quarterly")`, `"usa;quarterly"`).
#' @param limit Maximum number of results, those with the most series first.
#'   Default `Inf`: every related tag.
#'
#' @return A data frame of tags, as from [fred_tags()]. `series_count` counts
#'   the series that carry both that tag and the ones you named.
#'
#' @family tags
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   fred_related_tags("gdp")
#' })
#' options(op)
#' }
fred_related_tags <- function(tag_names, limit = Inf) {
  tag_names <- check_tag_names(tag_names)
  tags <- fred_tag_list("related_tags", limit = check_limit(limit),
                        tag_names = tag_names)
  new_fred_tbl(tags, query = list(endpoint = "related_tags",
                                  search_query = tag_names))
}


#' Fetch a list of tags, largest first
#'
#' FRED's own order is by number of series. Many tags tie, so pages in that
#' order repeated some tags and missed others. A list of more than one page is
#' read in order of name and then sorted.
#' @noRd
fred_tag_list <- function(endpoint, limit, ...) {
  one_page <- limit <= 1000
  items <- if (one_page) {
    fred_fetch_all(endpoint, "tags", ..., order_by = "series_count",
                   sort_order = "desc", limit = limit)
  } else {
    fred_fetch_all(endpoint, "tags", ..., order_by = "name", sort_order = "asc")
  }
  tags <- list_to_df(items, fred_cols$tag)
  if (nrow(tags)) {
    tags <- tags[order(-tags$series_count, tags$name, method = "radix"), , drop = FALSE]
    tags <- utils::head(tags, min(limit, nrow(tags)))
    rownames(tags) <- NULL
  }
  tags
}


#' Tag names as FRED wants them, separated by semicolons
#' @noRd
check_tag_names <- function(tag_names, call = parent.frame()) {
  if (!is.character(tag_names) || length(tag_names) == 0L || anyNA(tag_names) ||
      !all(nzchar(tag_names))) {
    cli::cli_abort("{.arg tag_names} must hold one or more tag names.", call = call)
  }
  paste(tag_names, collapse = ";")
}
