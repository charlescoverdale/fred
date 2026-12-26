# Reproducibility helpers: session manifests and vintage revision summaries.


#' Snapshot a session's FRED downloads as a YAML manifest
#'
#' Produces a YAML manifest describing one or more `fred_tbl` objects, with
#' query metadata, dimensions, date ranges, and an MD5 hash of each object.
#' Intended to be saved alongside paper code for reproducibility checks: if
#' the manifest still hashes to the same values, the data underlying the
#' analysis has not changed.
#'
#' The hash covers the column names and every value, with numbers to 15
#' significant digits. It does not cover the query, the version of R or the
#' computer, so the same data gives the same hash anywhere. Hashes from fred
#' 0.3.2 and earlier did depend on the version of R, and cannot be compared
#' with these.
#'
#' A manifest shows that data have changed, but not what they were. FRED
#' revises its series, so to be able to fetch the same data again, use
#' [fred_as_of()] with a fixed date.
#'
#' Pass `fred_tbl` objects positionally, named, or as a list. If passed a
#' bare list, names from the list are used; otherwise objects are labelled
#' `obj_1`, `obj_2`, ...
#'
#' @param ... `fred_tbl` objects (positional or named) or a single list of
#'   `fred_tbl` objects.
#' @param file Optional path to write the YAML manifest. If `NULL` (default),
#'   the manifest is returned as a `fred_manifest` object (printable).
#'
#' @return A `fred_manifest` object (a character string with an attached
#'   print method). If `file` is supplied, written to disk and returned
#'   invisibly.
#'
#' @family reproducibility
#' @export
#' @examples
#' x <- data.frame(date = as.Date("2024-01-01") + 0:2, value = c(1.5, 2, NA))
#' fred_manifest(x = x)
#'
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Needs an API key
#'   gdp <- fred_series("GDPC1", from = "2020-01-01")
#'   un  <- fred_series("UNRATE", from = "2020-01-01")
#'   fred_manifest(gdp = gdp, unrate = un)
#'   fred_manifest(gdp = gdp, file = file.path(tempdir(), "manifest.yml"))
#' })
#' options(op)
#' }
fred_manifest <- function(..., file = NULL) {
  args <- list(...)
  if (length(args) == 1L && is.list(args[[1L]]) && !is.data.frame(args[[1L]])) {
    args <- args[[1L]]
  }
  if (length(args) == 0L) {
    cli::cli_abort("{.fn fred_manifest} requires at least one object.")
  }
  ok <- vapply(args, is.data.frame, logical(1L))
  if (!all(ok)) {
    cli::cli_abort("All objects passed to {.fn fred_manifest} must be data frames.")
  }

  obj_names <- names(args)
  if (is.null(obj_names)) obj_names <- rep("", length(args))
  obj_names <- ifelse(nzchar(obj_names), obj_names,
                      sprintf("obj_%d", seq_along(args)))

  lines <- c(
    "# FRED manifest",
    sprintf("created: %s", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")),
    sprintf("r_version: %s", as.character(getRversion())),
    sprintf("fred_version: %s", as.character(utils::packageVersion("fred"))),
    sprintf("n_objects: %d", length(args)),
    "objects:"
  )

  for (i in seq_along(args)) {
    obj <- args[[i]]
    nm  <- obj_names[i]
    q   <- attr(obj, "fred_query") %||% list()
    h   <- .fred_hash_object(obj)

    lines <- c(lines,
      sprintf("  - name: %s", .yaml_text(nm)),
      sprintf("    rows: %d", nrow(obj)),
      sprintf("    cols: %d", ncol(obj)),
      sprintf("    md5: %s", h))

    if (!is.null(q$dataset)) {
      lines <- c(lines, sprintf("    dataset: %s", q$dataset))
    }
    if (!is.null(q$series_id)) {
      lines <- c(lines,
        sprintf("    series_id: [%s]", paste(q$series_id, collapse = ", ")))
    }
    if (!is.null(q$units) && nzchar(q$units)) {
      lines <- c(lines, sprintf("    units: %s", q$units))
    }
    if (!is.null(q$transform) && nzchar(q$transform)) {
      lines <- c(lines, sprintf("    transform: %s", q$transform))
    }
    if (!is.null(q$frequency) && nzchar(q$frequency)) {
      lines <- c(lines, sprintf("    frequency: %s", q$frequency))
    }
    if (is.character(q$aggregation)) {
      lines <- c(lines, sprintf("    aggregation: %s", q$aggregation))
    } else if (is.list(q$aggregation)) {
      lines <- c(lines, sprintf("    aggregated: %s by %s", q$aggregation$fun,
                                q$aggregation$by))
    }
    if (!is.null(q$interpolation)) {
      lines <- c(lines, sprintf("    interpolated: %s%s", q$interpolation,
                                if (is.null(q$interpolation_by)) "" else
                                  paste(" by", q$interpolation_by)))
    }
    if (!is.null(q$from)) lines <- c(lines, sprintf("    from: %s", q$from))
    if (!is.null(q$to)) lines <- c(lines, sprintf("    to: %s", q$to))
    if (!is.null(q$vintage) && nzchar(q$vintage)) {
      lines <- c(lines, sprintf("    vintage: %s",
                                gsub(",", ", ", q$vintage, fixed = TRUE)))
    }
    if (!is.null(q$endpoint)) {
      lines <- c(lines, sprintf("    endpoint: %s", q$endpoint))
    }
    if (!is.null(q$search_query)) {
      lines <- c(lines, sprintf("    search: %s", .yaml_text(q$search_query)))
    }
    if (!is.null(q$source)) {
      lines <- c(lines, sprintf("    source: %s", q$source))
    }
    if ("date" %in% names(obj) && inherits(obj$date, "Date") &&
        any(!is.na(obj$date))) {
      d <- obj$date
      lines <- c(lines, sprintf("    date_range: [%s, %s]",
                                format(min(d, na.rm = TRUE)),
                                format(max(d, na.rm = TRUE))))
    }
  }

  text <- paste(lines, collapse = "\n")
  class(text) <- c("fred_manifest", "character")

  if (!is.null(file)) {
    writeLines(unclass(text), file)
    cli::cli_inform("Wrote manifest to {.file {file}}.")
    return(invisible(text))
  }
  text
}


#' Print method for fred_manifest
#' @param x A `fred_manifest` object.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
print.fred_manifest <- function(x, ...) {
  cat(unclass(x), sep = "\n")
  cat("\n")
  invisible(x)
}


#' Summarise revision behaviour for a FRED series
#'
#' For each observation date, summarises how the value has been revised: how
#' many values have been published, the first and the current one, the total
#' revision (current minus first), the mean and standard deviation of the
#' changes, and how long the revising went on. Useful for choosing series for
#' real-time analysis (low-revision series are more reliable for nowcasting).
#'
#' **Use growth rates for GDP, price indexes and anything else with a base
#' year.** The levels of such a series are all rewritten when the base year
#' moves. Real GDP for the first quarter of 2022 rose by about 9 per cent in
#' September 2023 because it moved from 2012 to 2017 dollars, not because the
#' economy was larger than thought. With `units = "pca"` (growth at an annual
#' rate), `"pch"` or `"pc1"`, a change of base year has almost no effect.
#'
#' As in [fred_first_release()], values published before FRED's archive of the
#' series starts are not known. Their "first" value is the one that stood on
#' the archive's first day, and a warning says how many there are.
#'
#' @param series_id Character. A single FRED series ID.
#' @param from,to Optional observation date range.
#' @param units Character. Raw FRED units code. Default `"lin"` (levels). See
#'   Details for when to use another.
#' @param cache Logical. Cache the underlying vintage download for 24
#'   hours (see the `cache` argument of [fred_series()]). Default `TRUE`.
#'
#' @return A `fred_tbl` with one row per observation date and columns
#'   \describe{
#'     \item{`series_id`, `date`}{the observation}
#'     \item{`n_vintages`}{how many different values were published, one after
#'       another; a release that left the value as it was does not count}
#'     \item{`first_value`, `final_value`}{the first value published and the
#'       current one}
#'     \item{`revision_total`}{current minus first}
#'     \item{`revision_total_pct`}{the same as a percentage of the size of the
#'       first value; `NA` if that is zero. It means little for a series that is
#'       itself a rate}
#'     \item{`revision_mean`, `revision_sd`}{mean and standard deviation of the
#'       changes from one value to the next; `NA` with too few changes}
#'     \item{`days_to_final`}{days from the first publication to the current
#'       value's}
#'   }
#'
#' @family reproducibility
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Revisions to real GDP growth, in percentage points at an annual rate
#'   rev <- fred_vintage_revisions("GDPC1", from = "2018-01-01", units = "pca")
#'   summary(abs(rev$revision_total))
#' })
#' options(op)
#' }
fred_vintage_revisions <- function(series_id, from = NULL, to = NULL,
                                   cache = TRUE, units = "lin") {
  series_id <- check_series_id(series_id, single = TRUE)

  # Also warns where the first release is not known
  first <- fred_first_release(series_id, from = from, to = to, units = units,
                              cache = cache)
  v <- fred_all_vintages(series_id, from = from, to = to, units = units,
                         cache = cache)
  v <- as.data.frame(v)
  v <- v[!is.na(v$value), , drop = FALSE]
  if (nrow(v) == 0L) {
    cli::cli_abort("No vintages returned for series {.val {series_id}}.",
                   class = c("fred_error_not_found", "fred_error"))
  }

  v <- v[order(v$date, v$realtime_start), , drop = FALSE]
  g <- cumsum(!duplicated(v$date))
  start <- which(!duplicated(g))
  end <- c(start[-1L] - 1L, nrow(v))
  change <- c(NA, diff(v$value))
  change[start] <- NA
  over <- function(f, least) {
    vapply(split(change, g), function(x) {
      x <- x[!is.na(x)]
      if (length(x) >= least) f(x) else NA_real_
    }, numeric(1L), USE.NAMES = FALSE)
  }
  total <- v$value[end] - v$value[start]

  out <- data.frame(
    series_id          = series_id,
    date               = v$date[start],
    n_vintages         = end - start + 1L,
    first_value        = v$value[start],
    final_value        = v$value[end],
    revision_total     = total,
    revision_total_pct = ifelse(v$value[start] == 0, NA_real_,
                                total / abs(v$value[start]) * 100),
    revision_mean      = over(mean, 1L),
    revision_sd        = over(stats::sd, 2L),
    days_to_final      = as.integer(v$realtime_start[end] - v$realtime_start[start]),
    stringsAsFactors   = FALSE
  )
  new_fred_tbl(out, query = list(
    series_id = series_id,
    units = units,
    from = attr(first, "fred_query")$from,
    to = attr(first, "fred_query")$to,
    endpoint = "vintage_revisions"
  ))
}


#' Hash the names and values of a data frame
#'
#' Hashing R's own file format is no good: it holds the version of R, so the
#' same data gave a new hash after an upgrade.
#' @noRd
.fred_hash_object <- function(x) {
  text <- lapply(seq_along(x), function(i) {
    col <- x[[i]]
    value <- if (is.numeric(col) && !is.object(col)) {
      # -0 and 0 are the same number
      out <- sprintf("%.15g", as.double(col) + 0)
      out[is.na(col)] <- "NA"
      out
    } else if (inherits(col, "POSIXt")) {
      format(as.POSIXct(col), "%Y-%m-%d %H:%M:%S", tz = "UTC")
    } else {
      enc2utf8(as.character(col))
    }
    c(paste0("column ", enc2utf8(names(x)[i])), value)
  })
  .fred_md5(unlist(text))
}


#' MD5 sum of a character vector
#' @noRd
.fred_md5 <- function(x) {
  file <- tempfile("fred_md5_")
  on.exit(unlink(file), add = TRUE)
  con <- file(file, open = "wb")
  writeLines(enc2utf8(as.character(x)), con, sep = "\n", useBytes = TRUE)
  close(con)
  unname(tools::md5sum(file))
}


#' Quote text that YAML could read as something else
#' @noRd
.yaml_text <- function(x) {
  plain <- grepl("^[A-Za-z][A-Za-z0-9_.-]*$", x) &
    !tolower(x) %in% c("y", "n", "yes", "no", "on", "off", "true", "false", "null")
  ifelse(plain, x, paste0('"', gsub('(["\\\\])', "\\\\\\1", x), '"'))
}
