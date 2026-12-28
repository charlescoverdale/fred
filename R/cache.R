# Saved copies of downloads

#' @noRd
fred_cache_dir <- function() {
  dir <- getOption("fred.cache_dir", default = tools::R_user_dir("fred", "cache"))
  if (!is.character(dir) || length(dir) != 1L || is.na(dir) || !nzchar(dir)) {
    cli::cli_abort("Option {.code fred.cache_dir} must be the path of a single folder.")
  }
  dir
}


#' Hours before a saved copy is downloaded again
#'
#' FRED series gain observations and are revised with every release. The default
#' is 24 hours.
#' @noRd
fred_cache_ttl <- function() {
  ttl <- getOption("fred.cache_ttl", default = 24)
  if (!is.numeric(ttl) || length(ttl) != 1L || is.na(ttl) || ttl < 0) {
    cli::cli_abort("Option {.code fred.cache_ttl} must be a single non-negative number of hours.")
  }
  ttl
}


#' Take a result from the cache, or download it and save it
#'
#' If the download fails because the site cannot be reached or has failed, an
#' older copy is used, with a warning that gives its date.
#'
#' @param key File name without `.rds`.
#' @param cache `FALSE` to download whatever is saved. The new copy replaces the
#'   saved one.
#' @param download Function that downloads the result. `NULL` is not saved.
#' @param what What it is, for the warning.
#' @param ttl Hours before a copy is out of date.
#' @noRd
fred_cached <- function(key, cache, download, what, ttl = fred_cache_ttl()) {
  hit <- if (cache) fred_cache_read(key, ttl)
  if (!is.null(hit)) return(hit)

  failed <- NULL
  out <- tryCatch(download(), fred_error = function(e) {
    passing <- c("fred_error_network", "fred_error_upstream", "fred_error_rate_limit")
    old <- if (cache && inherits(e, passing)) fred_cache_read(key, Inf)
    if (is.null(old)) rlang::cnd_signal(e)
    failed <<- e
    old
  })
  if (is.null(failed)) {
    if (!is.null(out)) fred_cache_write(out, key)
  } else {
    saved <- format(file.mtime(fred_cache_file(key)), "%Y-%m-%d %H:%M")
    reason <- strsplit(conditionMessage(failed), "\n", fixed = TRUE)[[1L]][1L]
    cli::cli_warn(c(
      "Could not download {what}. This is the copy saved on {saved}.",
      "x" = "{reason}"
    ))
  }
  out
}


#' @noRd
fred_cache_file <- function(key) {
  file.path(fred_cache_dir(), paste0(key, ".rds"))
}


#' Read a saved result, or `NULL` if there is none worth using
#'
#' A file that cannot be read, such as one cut short by a full disk, counts as
#' missing, so the data are downloaded again.
#' @noRd
fred_cache_read <- function(key, ttl) {
  file <- fred_cache_file(key)
  if (!file.exists(file)) return(NULL)
  age <- as.numeric(difftime(Sys.time(), file.mtime(file), units = "hours"))
  if (age >= ttl) return(NULL)
  tryCatch(readRDS(file), error = function(e) NULL, warning = function(w) NULL)
}


#' Save a result
#'
#' @noRd
fred_cache_write <- function(x, key) {
  fred_save(fred_cache_file(key), function(part) saveRDS(x, part))
}


#' Write a file in the cache folder
#'
#' Written under another name and then renamed, so that a session stopped part
#' way never leaves half a file. A folder that cannot be written is no reason to
#' lose the download, so that is a warning.
#'
#' @param write Function that writes the file, given its name.
#' @return Whether it worked, invisibly.
#' @noRd
fred_save <- function(file, write) {
  dir <- dirname(file)
  ok <- tryCatch({
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
    part <- tempfile("fred_part_", tmpdir = dir)
    on.exit(unlink(part), add = TRUE)
    write(part)
    file.rename(part, file)
  }, error = function(e) FALSE, warning = function(w) FALSE)
  if (!isTRUE(ok)) {
    cli::cli_warn(
      c("Could not save the download in {.path {dir}}.",
        "i" = "Set another folder with {.code options(fred.cache_dir = )}."),
      .frequency = "once", .frequency_id = paste0("fred_cache_", dir)
    )
  }
  invisible(isTRUE(ok))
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
    "log)(_.*)?\\.rds|fred_(db_index|(md|qd)_[0-9]{4}-[0-9]{2}(_rev)?)\\.rds|",
    "fred_part_.+|historical.*fred-(md|qd).*\\.zip(\\.part)?)$"
  )
  files[grepl(pattern, basename(files)) & !dir.exists(files)]
}


#' Delete the saved downloads
#'
#' fred keeps what it downloads, so that running a script twice does not fetch
#' the data twice. `clear_cache()` deletes those files, and the next call
#' downloads again.
#'
#' The files are in `tools::R_user_dir("fred", "cache")`. To keep them somewhere
#' else, use `options(fred.cache_dir = "path")`. In a folder set that way, only
#' files that fred saved are deleted, and anything else there is left alone.
#'
#' A saved series is used for 24 hours and then downloaded again;
#' `options(fred.cache_ttl = 1)` makes that one hour. If FRED cannot be reached,
#' an older copy is used, with a warning that gives its date.
#'
#' @return `NULL`, invisibly.
#'
#' @family settings
#' @export
#' @examples
#' \donttest{
#' op <- options(fred.cache_dir = file.path(tempdir(), "fred"))
#' clear_cache()
#' options(op)
#' }
clear_cache <- function() {
  dir <- fred_cache_dir()
  files <- if (dir.exists(dir)) .fred_cache_files(dir) else character(0L)
  unlink(files, recursive = TRUE)
  left <- sum(file.exists(files))
  if (left > 0L) {
    cli::cli_abort("Could not delete {left} file{?s} in {.path {dir}}.")
  }
  others <- length(list.files(dir))
  cli::cli_inform(c(
    if (length(files)) "Deleted {length(files)} saved file{?s}." else "No saved files to delete.",
    "i" = if (others) "Left {others} other file{?s} or folder{?s} in {.path {dir}} alone."
  ))
  invisible(NULL)
}
