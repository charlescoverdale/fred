# Default plot method for fred_tbl.

#' Plot a fred_tbl
#'
#' Time-series plot for a `fred_tbl`. Detects long or wide format, draws one
#' line per series, and optionally shades NBER recession periods. Uses base
#' graphics so no extra dependencies are pulled in.
#'
#' For long-format input (`date`, `series_id`, `value`), one line per
#' `series_id`, or one per series and vintage for the result of
#' [fred_real_time_panel()]. For wide-format input (`date` plus one numeric
#' column per series), one line per numeric column. The result of
#' [fred_all_vintages()] has many values for each date, so it cannot be drawn
#' as it is.
#'
#' Recessions are shaded from the end of the peak month to the end of the
#' trough month, the days that [fred_recession_dates()] flags. Series with
#' missing values in between are drawn with gaps, except where a series of lower
#' frequency shares a wide table with one of higher frequency.
#'
#' @param x A `fred_tbl`.
#' @param recessions Logical. If `TRUE` (default), shade NBER recession
#'   periods that overlap the plotted date range.
#' @param legend Logical. If `TRUE` (default) and there are multiple series,
#'   add a top-left legend.
#' @param col Character. Optional vector of colours, one per series. Default
#'   uses a fixed six-colour qualitative palette, or HCL colours for >6 series.
#' @param type Character. Plot type, passed to [graphics::lines()]. Default
#'   `"l"` (line).
#' @param main,xlab,ylab Plot labels. Sensible defaults are inferred.
#' @param ... Other arguments passed to the initial [graphics::plot()] call.
#'
#' @return `x`, invisibly.
#'
#' @family fred_tbl methods
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Needs an API key
#'   gdp <- fred_series("GDPC1", from = "2000-01-01")
#'   plot(gdp)
#'
#'   panel <- fred_series(c("UNRATE", "CIVPART"), from = "2000-01-01",
#'                        format = "wide")
#'   plot(panel)
#' })
#' options(op)
#' }
plot.fred_tbl <- function(x, recessions = TRUE, legend = TRUE,
                          col = NULL, type = "l",
                          main = NULL, xlab = "", ylab = "value", ...) {
  if (!"date" %in% names(x)) {
    cli::cli_abort("{.fn plot.fred_tbl} needs a {.code date} column.")
  }
  if (nrow(x) == 0L) {
    cli::cli_abort("Cannot plot an empty {.cls fred_tbl}.")
  }

  q <- attr(x, "fred_query")
  shown <- x
  x <- as.data.frame(x)
  d <- as_dates(x$date, "x$date")

  if ("series_id" %in% names(x) && "value" %in% names(x)) {
    x$date <- d
    label <- as.character(x$series_id)
    if ("vintage_date" %in% names(x)) {
      label <- if (length(unique(label)) == 1L) {
        format(x$vintage_date)
      } else {
        paste(label, x$vintage_date)
      }
    }
    if (anyDuplicated(data.frame(label, d))) {
      cli::cli_abort(c(
        "Cannot plot more than one value of a series for the same date.",
        "i" = "To compare vintages, use {.fn fred_real_time_panel}."
      ))
    }
    series_names <- unique(label)
    series_data <- lapply(series_names, function(one) {
      g <- x[label == one, c("date", "value"), drop = FALSE]
      g[order(g$date), , drop = FALSE]
    })
    names(series_data) <- series_names
  } else {
    other <- setdiff(names(x), "date")
    is_num <- vapply(x[other], is.numeric, logical(1L))
    series_names <- other[is_num]
    if (length(series_names) == 0L) {
      cli::cli_abort("No numeric columns found to plot.")
    }
    series_data <- lapply(series_names, function(col_name) {
      data.frame(date = d, value = x[[col_name]])[order(d), , drop = FALSE]
    })
    names(series_data) <- series_names
  }

  n_series <- length(series_names)
  if (is.null(col)) {
    palette6 <- c("#1F77B4", "#FF7F0E", "#2CA02C",
                  "#D62728", "#9467BD", "#8C564B")
    col <- if (n_series <= length(palette6)) {
      palette6[seq_len(n_series)]
    } else {
      grDevices::hcl.colors(n_series, palette = "Dark 3")
    }
  }
  if (length(col) < n_series) col <- rep(col, length.out = n_series)

  xrng <- range(unlist(lapply(series_data, function(s) s$date)),
                na.rm = TRUE)
  y <- unlist(lapply(series_data, function(s) s$value))
  if (!any(is.finite(y))) {
    cli::cli_abort("All values are missing; nothing to plot.")
  }
  yrng <- range(y, finite = TRUE)

  if (is.null(main)) {
    if (!is.null(q$series_id)) {
      main <- if (length(q$series_id) <= 3L) {
        paste(q$series_id, collapse = ", ")
      } else {
        sprintf("%s + %d more", q$series_id[1L], length(q$series_id) - 1L)
      }
      if (!is.null(q$transform) && nzchar(q$transform)) {
        main <- sprintf("%s (%s)", main, q$transform)
      }
    } else {
      main <- ""
    }
  }

  # `xlim`, `ylim` or `xaxt` given in `...` win over the ones worked out here
  args <- list(...)
  if (!is.null(args$xlim)) args$xlim <- as_dates(args$xlim, "xlim")
  args <- c(args, list(xlim = as.Date(xrng), ylim = yrng, main = main,
                       xlab = xlab, ylab = ylab)[
                         setdiff(c("xlim", "ylim", "main", "xlab", "ylab"), names(args))])
  own_axis <- is.null(args$xaxt)
  args$xaxt <- "n"
  do.call(graphics::plot, c(list(as.Date(NA), NA_real_), args))
  if (own_axis) graphics::axis.Date(1, at = pretty(args$xlim))

  if (isTRUE(recessions)) {
    rec <- .fred_nber_recessions()
    start <- .next_month(rec$peak)
    end <- .next_month(rec$trough)
    overlap <- end > xrng[1L] & start <= xrng[2L]
    start <- start[overlap]
    end <- end[overlap]
    if (length(start) > 0L) {
      shade <- grDevices::adjustcolor("grey50", alpha.f = 0.2)
      edge <- graphics::par("usr")
      for (i in seq_along(start)) {
        graphics::rect(start[i], edge[3L], end[i], edge[4L], col = shade, border = NA)
      }
    }
  }

  for (i in seq_along(series_data)) {
    sd <- series_data[[i]]
    ok <- is.finite(sd$value)
    if (sum(ok) > 1L && !any(ok[-1L] & ok[-length(ok)])) {
      # A quarterly series beside a monthly one: no two values are next to each
      # other, so a line with gaps would show nothing at all
      sd <- sd[ok, , drop = FALSE]
      ok <- ok[ok]
    }
    graphics::lines(sd$date, sd$value, col = col[i], type = type)
    if (identical(type, "l")) {
      alone <- ok & !c(FALSE, ok[-length(ok)]) & !c(ok[-1L], FALSE)
      if (any(alone)) {
        graphics::points(sd$date[alone], sd$value[alone], col = col[i], pch = 16, cex = 0.6)
      }
    }
    series_data[[i]] <- sd
  }

  if (isTRUE(legend) && n_series > 1L) {
    draw <- function(where, ...) {
      graphics::legend(where, legend = series_names, col = col, lty = 1,
                       bty = "n", cex = 0.8, ...)
    }
    draw(.free_corner(series_data, function(where) draw(where, plot = FALSE)$rect))
  }

  invisible(shown)
}


#' The corner of a plot with the least data in it
#'
#' @param box A function that gives the legend's rectangle in a corner.
#' @noRd
.free_corner <- function(series_data, box) {
  corners <- c("topleft", "topright", "bottomleft", "bottomright")
  points <- do.call(rbind, lapply(series_data, function(s) {
    s <- s[is.finite(s$value), , drop = FALSE]
    if (nrow(s) < 2L) return(data.frame(x = as.numeric(s$date), y = s$value))
    stats::setNames(as.data.frame(stats::approx(as.numeric(s$date), s$value, n = 500L)),
                    c("x", "y"))
  }))
  inside <- vapply(corners, function(where) {
    b <- box(where)
    sum(points$x >= b$left & points$x <= b$left + b$w &
          points$y <= b$top & points$y >= b$top - b$h)
  }, numeric(1L))
  corners[which.min(inside)]
}
