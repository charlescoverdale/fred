# The guides and the README need FRED and an API key, which R CMD check must not
# depend on. So they are run here, by hand, and the results are committed. After
# changing a .orig file or README.Rmd, or for new data, run from the package
# root, with FRED_API_KEY set and the package installed:
#
#   Rscript vignettes/precompute.R
#
# Then read the results: text about the numbers may need changing too.

options(fred.cache_dir = tempfile("fred_"), httr2_progress = FALSE)
knit <- function(folder, guide) {
  old <- setwd(folder)
  on.exit(setwd(old))
  knitr::knit(paste0(guide, ".Rmd.orig"), paste0(guide, ".Rmd"), quiet = TRUE,
              envir = new.env(parent = globalenv()))
}
knit("vignettes", "inflation-revisions")
knit("vignettes/articles", "economy")
rmarkdown::render("README.Rmd", quiet = TRUE)
unlink("README.html")
