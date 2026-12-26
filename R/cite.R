# Citation helpers: produce machine-readable citations for FRED series.

#' Generate a citation for a FRED series
#'
#' Produces a citation string for a single FRED series in BibTeX, plain text,
#' or `bibentry` form. Works offline by default, with the series title if the
#' series is in [fred_catalogue()] and the series ID alone if not. An ID typed
#' wrongly is then not noticed.
#'
#' Pass `fetch_metadata = TRUE` to look the series up (this needs an API key).
#' The citation then has FRED's title and names the organisation that produces
#' the data, as FRED asks: the U.S. Bureau of Economic Analysis for GDP, for
#' instance. A series that FRED does not have is an error.
#'
#' Cite a specific vintage by passing `vintage_date`. This is essential for
#' reproducible research: a 2023 GDP figure published in October 2023 may
#' differ materially from the same observation as it appears today. The
#' citation then points to ALFRED, FRED's archive, and gives the vintage as
#' well as the day you looked it up. Use the date you gave to [fred_as_of()].
#'
#' @param series_id Character. A single FRED series ID.
#' @param vintage_date Optional character or Date. The vintage used. `NULL`
#'   (the default) cites the series as it stands on `accessed`.
#' @param format Character. One of `"bibtex"` (default), `"text"`, or
#'   `"bibentry"` (an R `utils::bibentry` object).
#' @param fetch_metadata Logical. If `TRUE`, look up the title and the
#'   source. Requires an API key. If FRED cannot be reached, the offline
#'   citation is given, with a warning. Default `FALSE`.
#' @param accessed Character or Date. The day the data were downloaded.
#'   Default today.
#'
#' @return A character string (`"bibtex"`, `"text"`) or a `bibentry` object.
#'
#' @family reproducibility
#' @export
#' @examples
#' # BibTeX without an API call
#' fred_cite_series("GDPC1")
#'
#' # Plain-text citation pinned to a vintage date
#' fred_cite_series("UNRATE", vintage_date = "2024-06-01", format = "text")
#'
#' \donttest{
#' try({
#'   # The official title and source (requires an API key)
#'   fred_cite_series("GDPC1", fetch_metadata = TRUE)
#' })
#' }
fred_cite_series <- function(series_id, vintage_date = NULL,
                             format = c("bibtex", "text", "bibentry"),
                             fetch_metadata = FALSE, accessed = Sys.Date()) {
  if (!is.character(series_id) || length(series_id) != 1L || is.na(series_id) ||
      !nzchar(trimws(series_id))) {
    cli::cli_abort("{.arg series_id} must be a single non-empty character string.")
  }
  series_id <- check_series_id(series_id)
  format <- match.arg(format)
  vintage_date <- check_date(vintage_date, "vintage_date")
  if (is.null(accessed)) cli::cli_abort("{.arg accessed} must be a single date.")
  accessed <- as.Date(check_date(accessed, "accessed"))

  known <- .fred_catalogue_data()
  title <- known$title[match(series_id, known$id)]
  publisher <- "Federal Reserve Bank of St. Louis"
  source <- publisher
  if (isTRUE(fetch_metadata)) {
    meta <- tryCatch(
      .fred_citation_data(series_id),
      fred_error = function(e) {
        # Citing a series that is not there is a mistake, not a passing fault
        if (inherits(e, "fred_error_not_found")) stop(e)
        cli::cli_warn(c(
          "Could not look up {.val {series_id}}, so the citation has no source.",
          "x" = "{conditionMessage(e)}"
        ))
        NULL
      }
    )
    if (!is.null(meta)) {
      title <- meta$title
      source <- meta$source
    }
  }
  title <- if (is.na(title)) series_id else sprintf("%s [%s]", title, series_id)

  if (is.null(vintage_date)) {
    site <- "FRED"
    url <- sprintf("https://fred.stlouisfed.org/series/%s", series_id)
    year <- as.integer(format(accessed, "%Y"))
    held <- sprintf("%s, %s", site, publisher)
  } else {
    site <- "ALFRED"
    url <- sprintf("https://alfred.stlouisfed.org/series?seid=%s", series_id)
    year <- as.integer(substr(vintage_date, 1L, 4L))
    held <- sprintf("%s, %s, vintage of %s", site, publisher,
                    .long_date(vintage_date))
  }
  key <- sprintf("%s_%s_%d", site, series_id, year)

  switch(
    format,
    bibtex = sprintf(
      paste(
        "@misc{%s,",
        "  title        = {%s},",
        "  author       = {%s},",
        "  publisher    = {%s},",
        "  year         = {%d},",
        "  url          = {%s},",
        "  urldate      = {%s},",
        "  note         = {%s}",
        "}", sep = "\n"),
      key, .bibtex_escape(title),
      paste0("{", vapply(source, .bibtex_escape, character(1L)), "}", collapse = " and "),
      .bibtex_escape(publisher), year, url, format(accessed, "%Y-%m-%d"),
      .bibtex_escape(held)
    ),
    text = sprintf(
      "%s (%d). %s. %s. %s. Accessed %s.",
      sub("([^.])$", "\\1.", paste(source, collapse = " and ")),
      year, title, held, url, .long_date(accessed)
    ),
    bibentry = utils::bibentry(
      bibtype  = "Misc",
      key      = key,
      # bibentry handles its own escaping; pass the unescaped title.
      title    = title,
      author   = do.call(c, lapply(source, function(s) utils::person(family = s))),
      year     = as.character(year),
      url      = url,
      note     = sprintf("%s. Accessed %s.", held, .long_date(accessed))
    )
  )
}


#' Title and producers of a series, from FRED
#' @noRd
.fred_citation_data <- function(series_id) {
  title <- fred_info(series_id)$title
  release <- fred_request("series/release", series_id = series_id)[["releases"]]
  sources <- fred_request("release/sources", release_id = release[[1L]]$id)[["sources"]]
  source <- vapply(sources, `[[`, character(1L), "name")
  if (!length(source)) source <- "Federal Reserve Bank of St. Louis"
  list(title = title, source = source)
}


#' A date in words, in English whatever the locale: "1 June 2024"
#' @noRd
.long_date <- function(d) {
  lt <- as.POSIXlt(as.Date(d))
  sprintf("%d %s %d", lt$mday, month.name[lt$mon + 1L], lt$year + 1900L)
}


#' Escape characters that have a special meaning in BibTeX
#'
#' In one pass, so that the braces of one replacement are not taken for text by
#' the next.
#' @noRd
.bibtex_escape <- function(x) {
  special <- c("\\" = "\\textbackslash{}", "&" = "\\&", "%" = "\\%",
               "$" = "\\$", "#" = "\\#", "_" = "\\_", "~" = "\\~{}",
               "^" = "\\^{}", "{" = "\\{", "}" = "\\}")
  chars <- strsplit(x, "", fixed = TRUE)[[1L]]
  hit <- match(chars, names(special))
  chars[!is.na(hit)] <- special[hit[!is.na(hit)]]
  paste(chars, collapse = "")
}
