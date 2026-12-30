# The line on top of tables stacked with rbind().

test_that("the line of a stack leaves out what is not the same for all its tables", {
  one <- function(id, ...) {
    new_fred_tbl(data.frame(date = as.Date("2026-01-01"), series_id = id, value = 1), list(series_id = id, ...))
  }
  growth <- one("GDPC1", units = "pc1", transform = "yoy_pct", frequency = "q")
  both <- rbind(growth, one("GDPC1", units = "lin", frequency = "q"))
  expect_identical(capture.output(print(both))[1L], "# FRED: 1 series \u00b7 2 obs \u00b7 freq=q")
  expect_identical(attr(rbind(growth, one("UNRATE", units = "pc1", transform = "yoy_pct", frequency = "q")), "fred_query"),
                   list(series_id = c("GDPC1", "UNRATE"), units = "pc1", transform = "yoy_pct", frequency = "q"))
  expect_identical(attr(rbind(growth, growth), "fred_query"), attr(growth, "fred_query"))
  expect_identical(attr(rbind(NULL, growth), "fred_query"), attr(growth, "fred_query"))
  # Two vintages: the rows of fred_as_of() carry their date, those of FRED-MD do not
  md <- function(v) new_fred_tbl(data.frame(date = as.Date("2023-01-01"), series_id = "RPI", value = 1), list(dataset = "FRED-MD", vintage = v))
  expect_identical(attr(rbind(md("2024-01"), md("2025-06")), "fred_query"), list(dataset = "FRED-MD"))
  expect_identical(attr(rbind(md("2024-01"), md("2024-01")), "fred_query"), list(dataset = "FRED-MD", vintage = "2024-01"))
  mixed <- rbind(growth, data.frame(date = as.Date("2026-02-01"), series_id = "MINE", value = 2))
  expect_identical(capture.output(print(mixed))[1L], "# FRED: 2 series \u00b7 2 obs")
  expect_identical(mixed$value, c(1, 2))
})
