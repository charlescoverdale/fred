# Used by precompute.R when it builds the guides. Not part of the package.
knitr::opts_chunk$set(collapse = TRUE, comment = "#>", message = FALSE, warning = FALSE, error = FALSE,
                      fig.path = paste0("figure-", sub("[.].*", "", knitr::current_input()), "-"),
                      fig.width = 7, fig.height = 4.2, dpi = 96)
# A plain image with its alt text, and no "plot of chunk" caption
knitr::knit_hooks$set(plot = function(x, options) {
  sprintf('\n<img src="%s" alt="%s" width="100%%" />\n', x, options$fig.alt)
})
options(width = 95)
one <- function(x) formatC(x, format = "f", digits = 1)
two <- function(x) formatC(x, format = "f", digits = 2)
day <- function(d) trimws(format(d, "%e %B %Y"))
