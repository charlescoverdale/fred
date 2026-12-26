#' @noRd
fred_cache_dir <- function() {
  getOption("fred.cache_dir", default = tools::R_user_dir("fred", "cache"))
}


#' Cache lifetime in hours, respecting the fred.cache_ttl option
#'
#' FRED series gain observations and are revised with every release, so a
#' cached copy older than this is fetched again. The default is 24 hours.
#' @noRd
fred_cache_ttl <- function() {
  ttl <- getOption("fred.cache_ttl", default = 24)
  if (!is.numeric(ttl) || length(ttl) != 1L || is.na(ttl) || ttl < 0) {
    cli::cli_abort("Option {.code fred.cache_ttl} must be a single non-negative number of hours.")
  }
  ttl
}


#' Read a cached result, or `NULL` if there is none worth using
#'
#' A file that cannot be read, such as one cut short by a full disk, counts as
#' missing, so the data are downloaded again.
#'
#' @param key File name without `.rds`.
#' @param cache `FALSE` to ignore the cache.
#' @param ttl Hours before a copy is out of date.
#' @noRd
fred_cache_read <- function(key, cache = TRUE, ttl = fred_cache_ttl()) {
  file <- file.path(fred_cache_dir(), paste0(key, ".rds"))
  if (!isTRUE(cache) || !file.exists(file)) return(NULL)
  age <- as.numeric(difftime(Sys.time(), file.info(file)$mtime, units = "hours"))
  if (age >= ttl) return(NULL)
  tryCatch(readRDS(file), error = function(e) NULL, warning = function(w) NULL)
}


#' Save a result in the cache
#'
#' Written under another name and then renamed, so that a session stopped part
#' way never leaves half a file. A cache that cannot be written is no reason to
#' lose the download, so that is a warning.
#' @noRd
fred_cache_write <- function(x, key) {
  dir <- fred_cache_dir()
  file <- file.path(dir, paste0(key, ".rds"))
  ok <- tryCatch({
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
    part <- tempfile("fred_part_", tmpdir = dir)
    on.exit(unlink(part), add = TRUE)
    saveRDS(x, part)
    file.rename(part, file)
  }, error = function(e) FALSE, warning = function(w) FALSE)
  if (!isTRUE(ok)) {
    cli::cli_warn(
      c("Could not save the download in {.path {dir}}.",
        "i" = "Set another folder with {.code options(fred.cache_dir = )}."),
      .frequency = "once", .frequency_id = paste0("fred_cache_", dir)
    )
  }
  invisible(ok)
}


# The files in the cache folder that this package wrote. The default folder
# is the package's own. A folder set with options(fred.cache_dir = ) may
# also hold the user's work, so there only files with the names this package
# gives them count.
.fred_cache_files <- function(dir) {
  files <- list.files(dir, full.names = TRUE)
  own <- tools::R_user_dir("fred", "cache")
  if (normalizePath(dir, mustWork = FALSE) == normalizePath(own, mustWork = FALSE)) {
    return(files)
  }
  pattern <- paste0(
    "^(obs_.+_(lin|chg|ch1|pch|pc1|pca|cch|cca|",
    "log)(_.*)?\\.rds|fred_(db_index|md_.+|qd_.+)\\.rds|",
    "fred_part_.+|.*fred-(md|qd).*\\.zip)$"
  )
  files[grepl(pattern, basename(files)) & !dir.exists(files)]
}

# How many other files and folders are in the cache folder.
.fred_cache_others <- function(dir) {
  length(setdiff(list.files(dir), basename(.fred_cache_files(dir))))
}

#' Clear the fred cache
#'
#' Deletes all locally cached FRED data files. The next call to any data
#' function will re-download from the FRED API.
#'
#' In a folder set with `options(fred.cache_dir = )`, only files that fred
#' downloaded are deleted. Anything else there is left alone.
#'
#' @return Invisible `NULL`.
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = file.path(tempdir(), "fred"))
#' clear_cache()
#' options(op)
#' }
clear_cache <- function() {
  cache_dir <- fred_cache_dir()
  if (dir.exists(cache_dir)) {
    files <- .fred_cache_files(cache_dir)
    others <- .fred_cache_others(cache_dir)
    if (length(files)) unlink(files, recursive = TRUE)
    cli::cli_inform("Cache cleared.")
    if (others > 0L) {
      cli::cli_inform("Left {others} other file{?s} or folder{?s} there alone.")
    }
  } else {
    cli::cli_inform("No cache to clear.")
  }
  invisible(NULL)
}


#' Inspect the local fred cache
#'
#' Returns information about the local cache: where it lives, how many
#' files it contains, and how much disk space they take. Useful when
#' debugging stale results or deciding whether to call [clear_cache()].
#'
#' @return A list with elements `dir`, `n_files`, `size_bytes`,
#'   `size_human`, and `files` (a data frame with `name`, `size_bytes`,
#'   and `modified` columns). Returns the same shape with zero counts
#'   if the cache directory does not yet exist.
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = file.path(tempdir(), "fred"))
#' fred_cache_info()
#' options(op)
#' }
fred_cache_info <- function() {
  cache_dir <- fred_cache_dir()
  empty_files <- data.frame(
    name = character(0L),
    size_bytes = numeric(0L),
    modified = as.POSIXct(character(0L)),
    stringsAsFactors = FALSE
  )
  if (!dir.exists(cache_dir)) {
    return(list(
      dir = cache_dir,
      n_files = 0L,
      size_bytes = 0,
      size_human = "0 B",
      files = empty_files
    ))
  }
  paths <- .fred_cache_files(cache_dir)
  if (length(paths) == 0L) {
    return(list(
      dir = cache_dir,
      n_files = 0L,
      size_bytes = 0,
      size_human = "0 B",
      files = empty_files
    ))
  }
  info <- file.info(paths)
  files <- data.frame(
    name = basename(paths),
    size_bytes = info$size,
    modified = info$mtime,
    stringsAsFactors = FALSE
  )
  files <- files[order(-files$size_bytes), , drop = FALSE]
  rownames(files) <- NULL
  total <- sum(files$size_bytes)
  list(
    dir = cache_dir,
    n_files = nrow(files),
    size_bytes = total,
    size_human = format_bytes(total),
    files = files
  )
}


#' @noRd
format_bytes <- function(x) {
  if (is.na(x) || x < 1024) return(paste0(x, " B"))
  units <- c("KB", "MB", "GB", "TB")
  i <- 0L
  while (x >= 1024 && i < length(units)) {
    x <- x / 1024
    i <- i + 1L
  }
  sprintf("%.1f %s", x, units[i])
}
