# The class of the package's data frames

#' Give a data frame the class `fred_tbl`
#'
#' @param query A list that says what was asked for. It becomes the attribute
#'   `fred_query`.
#' @noRd
new_fred_tbl <- function(df, query = list()) {
  if (!is.data.frame(df)) {
    df <- as.data.frame(df, stringsAsFactors = FALSE)
  }
  attr(df, "fred_query") <- query
  class(df) <- c("fred_tbl", "data.frame")
  df
}


#' Print FRED data
#'
#' Prints a line that says what the table holds, such as the number of series
#' and the transformation, and then the table. A table with more than 20 columns,
#' such as FRED-MD, shows only its first 8 columns and 10 rows.
#'
#' @param x A data frame from this package.
#' @param ... Passed on to [print.data.frame()].
#' @return `x`, invisibly.
#' @family fred_tbl methods
#' @export
print.fred_tbl <- function(x, ...) {
  cat(sprintf("# FRED: %s\n", .fred_tbl_header(x)))
  # A wide panel such as FRED-MD (over 100 columns) would fill the console,
  # so show a corner of it.
  if (ncol(x) > 20L) {
    y <- as.data.frame(x)
    attr(y, "fred_query") <- NULL
    n_rows <- min(nrow(y), 10L)
    print(y[seq_len(n_rows), seq_len(8L), drop = FALSE], ...)
    cat(sprintf(
      "# ... %d more columns%s. Use as.data.frame() to print it all.\n",
      ncol(y) - 8L,
      if (nrow(y) > n_rows) sprintf(" and %d more rows", nrow(y) - n_rows) else ""
    ))
    return(invisible(x))
  }
  NextMethod()
}


#' Summarise FRED data
#'
#' Prints the series, the size of the table and the range of its dates and
#' values.
#'
#' @param object A data frame from this package.
#' @param ... Passed on to [summary.data.frame()].
#' @return R's usual summary of a data frame, invisibly. `print()` it to see the
#'   quartiles of each column.
#' @family fred_tbl methods
#' @export
summary.fred_tbl <- function(object, ...) {
  q <- attr(object, "fred_query")
  cat(sprintf("FRED query summary: %s\n", .fred_tbl_header(object)))
  cat(sprintf("  rows: %d  cols: %d\n", nrow(object), ncol(object)))
  if (!is.null(q$series_id)) {
    cat(sprintf("  series: %s\n", paste(q$series_id, collapse = ", ")))
  }
  if (!is.null(q$transform) && nzchar(q$transform)) {
    cat(sprintf("  transform: %s\n", q$transform))
  }
  if ("date" %in% names(object) && nrow(object) > 0L) {
    d <- object$date
    if (inherits(d, "Date") && any(!is.na(d))) {
      cat(sprintf("  date range: %s to %s\n",
                  format(min(d, na.rm = TRUE)),
                  format(max(d, na.rm = TRUE))))
    }
  }
  if ("value" %in% names(object) && nrow(object) > 0L && is.numeric(object$value)) {
    rng <- suppressWarnings(range(object$value, na.rm = TRUE))
    if (all(is.finite(rng))) {
      cat(sprintf("  value range: %.4g to %.4g\n", rng[1L], rng[2L]))
    }
  }
  cat("\n")
  invisible(NextMethod())
}


#' Take part of a FRED table
#'
#' Works as for any data frame, and keeps the line on top that says what the
#' table holds.
#'
#' @param x A data frame from this package.
#' @param i,j Rows and columns.
#' @param ... Passed on to `[.data.frame`.
#' @param drop As for any data frame: `TRUE`, the default, turns a single column
#'   into a vector.
#' @return A data frame of class `fred_tbl`, or a vector.
#' @family fred_tbl methods
#' @export
`[.fred_tbl` <- function(x, i, j, ..., drop = TRUE) {
  q <- attr(x, "fred_query")
  out <- NextMethod()
  if (is.data.frame(out)) {
    attr(out, "fred_query") <- q
    class(out) <- c("fred_tbl", "data.frame")
  }
  out
}


# rbind() would leave the first table's line on top of all the rows. The line of a stack
# leaves out what is not the same for all its tables, such as the transformation.
#' @export
rbind.fred_tbl <- function(..., deparse.level = 1, make.row.names = TRUE,
                           stringsAsFactors = FALSE, factor.exclude = TRUE) {
  out     <- rbind.data.frame(..., make.row.names = make.row.names,
                              stringsAsFactors = stringsAsFactors,
                              factor.exclude = factor.exclude)
  tables  <- Filter(length, list(...))
  queries <- lapply(tables, attr, "fred_query")
  fields  <- unique(unlist(lapply(queries, names)))
  query   <- list()
  for (f in fields) {
    values <- lapply(queries, `[[`, f)
    if (length(unique(values)) == 1L) {
      query[[f]] <- values[[1L]]
    } else if (f == "series_id") {
      query[[f]] <- unique(unlist(values))
    } else if (f == "vintage" && !any(vapply(values, is.null, NA)) &&
               !"first_release" %in% unlist(values) &&
               !any(vapply(queries, function(q) "dataset" %in% names(q), NA))) {
      # Several days of fred_as_of(): the rows say which, and plot() draws a line for each.
      # The rows of FRED-MD and FRED-QD do not say, so there the line leaves it out.
      query[[f]] <- values[[1L]]
    }
  }
  attr(out, "fred_query") <- query
  out
}


#' Build the one-line header for a fred_tbl
#'
#' Detects the query type from the metadata and assembles a compact header
#' string. Used by both `print.fred_tbl()` and `summary.fred_tbl()`.
#' @noRd
.fred_tbl_header <- function(x) {
  q <- attr(x, "fred_query")
  parts <- character(0L)

  if (!is.null(q$dataset)) {
    long <- all(c("series_id", "value") %in% names(x))
    n_series <- if (long) length(unique(x$series_id)) else ncol(x) - 1L
    n_dates <- if ("date" %in% names(x)) length(unique(x$date)) else nrow(x)
    period <- if (identical(q$dataset, "FRED-QD")) "quarters" else "months"
    parts <- c(parts, q$dataset, paste("vintage", q$vintage),
               sprintf("%d series", n_series),
               sprintf("%d %s", n_dates, period))
    if (!is.null(q$transform)) parts <- c(parts, "transformed")
  } else if (!is.null(q$series_id)) {
    # Count what is there: the result may have been filtered since
    n_series <- if ("series_id" %in% names(x)) {
      length(unique(x$series_id))
    } else {
      sum(names(x) %in% q$series_id)
    }
    if (n_series == 0L) n_series <- length(q$series_id)
    parts <- c(parts, sprintf("%d series", n_series))
    parts <- c(parts, sprintf("%d obs", nrow(x)))
    if (!is.null(q$units) && nzchar(q$units) && q$units != "lin") {
      parts <- c(parts, paste0("units=", q$units))
    }
    if (!is.null(q$transform) && nzchar(q$transform)) {
      parts <- c(parts, paste0("transform=", q$transform))
    }
    if (!is.null(q$frequency) && nzchar(q$frequency)) {
      parts <- c(parts, paste0("freq=", q$frequency))
    }
    if (identical(q$vintage, "first_release")) {
      parts <- c(parts, "first release")
    } else if (!is.null(q$vintage)) {
      # Several dates, if results of fred_as_of() have been stacked
      days <- unique(c(x[["realtime_start"]], as.Date(character(0L))))
      parts <- c(parts, if (length(days) > 1L) {
        sprintf("as of %d dates", length(days))
      } else {
        paste0("as_of=", q$vintage)
      })
    }
  } else if (!is.null(q$endpoint)) {
    parts <- c(parts, q$endpoint)
    if (!is.null(q$search_query)) {
      parts <- c(parts, sprintf("query='%s'", q$search_query))
    }
    if (!is.null(q$release_id)) {
      parts <- c(parts, sprintf("release=%d", as.integer(q$release_id)))
    }
    parts <- c(parts, sprintf("%d row%s", nrow(x), if (nrow(x) == 1L) "" else "s"))
  } else {
    parts <- c(parts, sprintf("%d row%s", nrow(x), if (nrow(x) == 1L) "" else "s"))
  }

  paste(parts, collapse = " \u00b7 ")
}
