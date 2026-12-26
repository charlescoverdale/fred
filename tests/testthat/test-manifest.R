make_tbl <- function(name = "GDPC1", n = 12L) {
  d <- seq(as.Date("2020-01-01"), by = "quarter", length.out = n)
  new_fred_tbl(
    data.frame(date = d, series_id = name, value = seq_len(n) + 0.0),
    query = list(series_id = name, units = "lin", frequency = "q")
  )
}

# ---- fred_manifest --------------------------------------------------------

test_that("fred_manifest returns a fred_manifest character object", {
  m <- fred_manifest(gdp = make_tbl("GDPC1"))
  expect_s3_class(m, "fred_manifest")
  expect_match(unclass(m)[1L], "FRED manifest")
  expect_match(unclass(m), "n_objects: 1", all = FALSE)
  expect_match(unclass(m), "name: gdp", all = FALSE)
  expect_match(unclass(m), "md5:", all = FALSE)
})

test_that("fred_manifest accepts multiple objects positionally", {
  m <- fred_manifest(make_tbl("A"), make_tbl("B"))
  expect_match(unclass(m), "n_objects: 2", all = FALSE)
  expect_match(unclass(m), "name: obj_1", all = FALSE)
  expect_match(unclass(m), "name: obj_2", all = FALSE)
})

test_that("fred_manifest accepts a list", {
  m <- fred_manifest(list(gdp = make_tbl("A"), un = make_tbl("B")))
  expect_match(unclass(m), "name: gdp", all = FALSE)
  expect_match(unclass(m), "name: un", all = FALSE)
})

test_that("fred_manifest writes to file when path given", {
  tf <- tempfile(fileext = ".yml")
  on.exit(unlink(tf), add = TRUE)
  res <- fred_manifest(x = make_tbl(), file = tf)
  expect_true(file.exists(tf))
  text <- readLines(tf)
  expect_match(paste(text, collapse = "\n"), "FRED manifest")
  expect_s3_class(res, "fred_manifest")
})

test_that("fred_manifest hash is deterministic for identical inputs", {
  a <- make_tbl("X")
  b <- make_tbl("X")
  ma <- unclass(fred_manifest(a))
  mb <- unclass(fred_manifest(b))
  # Extract the md5 line; created/timestamp will differ
  hash_a <- grep("md5:", strsplit(ma, "\n")[[1L]], value = TRUE)
  hash_b <- grep("md5:", strsplit(mb, "\n")[[1L]], value = TRUE)
  expect_equal(hash_a, hash_b)
})

test_that("fred_manifest hash changes for different inputs", {
  a <- make_tbl("X")
  b <- make_tbl("Y")
  ha <- grep("md5:", strsplit(unclass(fred_manifest(a)), "\n")[[1L]],
             value = TRUE)
  hb <- grep("md5:", strsplit(unclass(fred_manifest(b)), "\n")[[1L]],
             value = TRUE)
  expect_false(identical(ha, hb))
})

test_that("fred_manifest validates inputs", {
  expect_error(fred_manifest(), "at least one object")
  expect_error(fred_manifest("not_a_df"), "must be data frames")
})

test_that("fred_manifest print returns invisibly", {
  m <- fred_manifest(make_tbl())
  out <- capture.output(p <- print(m))
  expect_s3_class(p, "fred_manifest")
  expect_true(any(grepl("FRED manifest", out)))
})

# ---- fred_vintage_revisions -----------------------------------------------

test_that("fred_vintage_revisions validates inputs", {
  expect_error(fred_vintage_revisions(c("A", "B")), "single character")
  expect_error(fred_vintage_revisions(123), "single character")
})

test_that("fred_vintage_revisions returns expected structure (live)", {
  skip_without_key()
  withr::with_options(list(fred.cache_dir = tempdir()), {
    rev <- fred_vintage_revisions("GDPC1", from = "2020-01-01")
    expect_s3_class(rev, "fred_tbl")
    expect_true(all(c("series_id", "date", "n_vintages", "first_value",
                      "final_value", "revision_total", "revision_total_pct",
                      "revision_mean", "revision_sd", "days_to_final") %in%
                    names(rev)))
    expect_gt(nrow(rev), 0L)
  })
})

test_that("a hash depends on the data alone, and on all of them", {
  x <- data.frame(date = as.Date(c("2024-01-01", "2024-04-01")), series_id = "GDPC1",
                  value = c(100, NA))
  # The text that is hashed, written out by hand
  file <- withr::local_tempfile()
  writeBin(charToRaw(paste0("column date\n2024-01-01\n2024-04-01\ncolumn series_id\n",
                            "GDPC1\nGDPC1\ncolumn value\n100\nNA\n")), file)
  expect_equal(.fred_hash_object(x), unname(tools::md5sum(file)))
  expect_equal(.fred_hash_object(new_fred_tbl(x, query = list(units = "lin"))), .fred_hash_object(x))
  for (change in list(list(1L, 3L, 100.001), list(2L, 3L, 0), list(1L, 2L, "GDP"))) {
    y <- x
    y[change[[1L]], change[[2L]]] <- change[[3L]]
    expect_false(.fred_hash_object(y) == .fred_hash_object(x))
  }
  expect_false(.fred_hash_object(x[2:1, ]) == .fred_hash_object(x))
})

test_that("a name that YAML would misread is quoted", {
  m <- fred_manifest("real gdp: 2024" = make_tbl(), no = make_tbl())
  expect_match(m, 'name: "real gdp: 2024"', fixed = TRUE)
  expect_match(m, 'name: "no"', fixed = TRUE)
})

test_that("revisions are measured from the first number published", {
  local_archive("GDPC1", gdp_archive)
  r <- fred_vintage_revisions("GDPC1", from = "2022-01-01")
  expect_equal(r$n_vintages, c(4L, 3L, 1L))
  expect_equal(r$first_value, c(19735.895, 19681.682, 20021.721))
  expect_equal(r$final_value, c(19924.088, 19895.271, 20021.721))
  expect_equal(r$revision_total, c(188.193, 213.589, 0))
  expect_equal(r$revision_total_pct, 100 * c(188.193, 213.589, 0) / r$first_value)
  expect_equal(r$revision_mean, c(188.193 / 3, 213.589 / 2, NA))
  expect_equal(r$revision_sd, c(sd(c(-4.776, -3.201, 196.170)), sd(c(17.783, 195.806)), NA))
  expect_equal(r$days_to_final, c(154L, 63L, 0L))
})

test_that("the size of a revision to a negative number has the right sign", {
  local_archive("X", data.frame(date = "2020-04-01", value = c(-32.9, -31.4),
                                published = c("2020-07-30", "2020-09-30"),
                                replaced = c("2020-09-30", NA)))
  r <- quiet(fred_vintage_revisions("X"))
  expect_equal(r$revision_total_pct, 100 * 1.5 / 32.9)
})
