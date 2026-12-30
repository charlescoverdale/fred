#' Plot FRED data
#'
#' Draws a line for each series, with recessions shaded in grey. It uses R's own
#' graphics, so you can add to it with [graphics::abline()] and the like.
#'
#' It takes the long or the wide result of [fred_series()]. If results of
#' [fred_as_of()] for several dates have been stacked, each date gets a line.
#'
#' Recessions are shaded on the days that [fred_recession_dates()] flags. A gap
#' in a series is a gap in its line, except where a quarterly series shares a wide
#' table with a monthly one.
#'
#' @param x A data frame from this package with a `date` column.
#' @param recessions `TRUE` (the default) shades recessions.
#' @param legend `TRUE` (the default) adds a legend if there are several lines,
#'   in the emptiest corner.
#' @param col Optional colours, one for each line.
#' @param type Type of line, as in [graphics::lines()]. Default `"l"`.
#' @param main,xlab,ylab Title and axis labels.
#' @param ... Passed on to [graphics::plot()], such as `ylim` or `las`.
#'
#' @return `x`, invisibly.
#'
#' @family fred_tbl methods
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   gdp <- fred_series("GDPC1", from = "2000-01-01")
#'   plot(gdp, main = "US real GDP", ylab = "Billions of 2017 dollars")
#' })
#' options(op)
#' }
plot.fred_tbl <- function(x, recessions = TRUE, legend = TRUE,
                          col = NULL, type = "l",
                          main = NULL, xlab = "", ylab = "value", ...) {
  if (!"date" %in% names(x)) {
    cli::cli_abort("Cannot plot a table without a {.code date} column.")
  }
  if (nrow(x) == 0L) {
    cli::cli_abort("Cannot plot an empty table.")
  }

  q <- attr(x, "fred_query")
  shown <- x
  x <- as.data.frame(x)
  d <- as_dates(x$date, "x$date")

  if ("series_id" %in% names(x) && "value" %in% names(x)) {
    x$date <- d
    label <- as.character(x$series_id)
    if (is.character(q$vintage) && q$vintage != "first_release" &&
        length(unique(x$realtime_start)) > 1L) {
      # Results of fred_as_of() for several dates, stacked
      label <- if (length(unique(label)) == 1L) {
        format(x$realtime_start)
      } else {
        paste(label, x$realtime_start)
      }
    }
    if (anyDuplicated(data.frame(label, d))) {
      cli::cli_abort("Cannot plot more than one value of a series for the same date.")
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
  # A log axis has no room for zero or less. plot() leaves those points out and says so
  on_log <- grepl("y", paste(list(...)$log, collapse = ""), fixed = TRUE)
  if (on_log && any(y > 0, na.rm = TRUE)) y <- y[!is.na(y) & y > 0]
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
    overlap <- end > min(args$xlim) & start <= max(args$xlim)
    start <- start[overlap]
    end <- end[overlap]
    if (length(start) > 0L) {
      shade <- grDevices::adjustcolor("grey50", alpha.f = 0.2)
      edge <- graphics::par("usr")
      if (graphics::par("ylog")) edge[3:4] <- 10^edge[3:4]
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
  ylog <- graphics::par("ylog")
  points <- do.call(rbind, lapply(series_data, function(s) {
    s <- s[is.finite(s$value) & (!ylog | s$value > 0), , drop = FALSE] # a log axis has no room for the rest
    if (nrow(s) < 2L) return(data.frame(x = as.numeric(s$date), y = s$value))
    stats::setNames(as.data.frame(stats::approx(as.numeric(s$date), s$value, n = 500L)),
                    c("x", "y"))
  }))
  inside <- vapply(corners, function(where) {
    b <- box(where)
    if (ylog) points$y <- log10(points$y)
    sum(points$x >= b$left & points$x <= b$left + b$w &
          points$y <= b$top & points$y >= b$top - b$h)
  }, numeric(1L))
  corners[which.min(inside)]
}
