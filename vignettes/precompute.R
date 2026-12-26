# The guides and the README need FRED and an API key, which R CMD check must not
# depend on. So they are run here, by hand, and the results are committed. After
# changing a .orig file or README.Rmd, or for new data, run from the package
# root, with FRED_API_KEY set:
#
#   Rscript vignettes/precompute.R
#
# Then read the results: text about the numbers may need changing too.

pkgload::load_all(".", quiet = TRUE, helpers = FALSE)
options(fred.cache_dir = tempfile("fred_"), httr2_progress = FALSE)

old <- setwd("vignettes")
for (guide in c("fred", "multi-series-workflows", "inflation-revisions", "nowcasting-with-fred")) {
  knitr::knit(paste0(guide, ".Rmd.orig"), paste0(guide, ".Rmd"), quiet = TRUE,
              envir = new.env(parent = globalenv()))
}
setwd(old)
knitr::knit("README.Rmd", "README.md", quiet = TRUE, envir = new.env(parent = globalenv()))
