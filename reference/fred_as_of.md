# Get a series as it stood on a past date

Economic figures are revised after they are published. `fred_as_of()`
gives the figures that were in FRED at the end of a given day: what a
forecaster or a policymaker could see then.

## Usage

``` r
fred_as_of(
  series_id,
  date,
  from = NULL,
  to = NULL,
  units = "lin",
  frequency = NULL,
  aggregation = "avg",
  cache = TRUE
)
```

## Arguments

- series_id:

  One or more FRED series IDs, such as `"GDP"` or
  `c("GDP", "UNRATE", "CPIAUCSL")`. Case does not matter; results use
  capitals, as FRED does.

- date:

  The past date: a `Date` or a `"YYYY-MM-DD"` string.

- from, to:

  Optional first and last date: a `Date` or a `"YYYY-MM-DD"` string.
  FRED includes the period that `from` falls in, so the first row can
  have an earlier date: a quarterly series from `2026-06-15` starts on
  `2026-04-01`.

- units:

  FRED's code for a transformation, as in
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md).
  Default `"lin"`, for none. Growth rates use only the figures of that
  day.

- frequency:

  A lower frequency to turn the series into: `"d"` (daily), `"w"`
  (weekly), `"bw"` (every two weeks), `"m"` (monthly), `"q"`
  (quarterly), `"sa"` (twice a year) or `"a"` (annual). `NULL`, the
  default, keeps the series' own. A higher frequency is an error. For a
  daily or weekly series, FRED fills in the newest period once most of
  its figures are in. A message says so if that period is not over, or
  if it is over but its last figures do not seem to be out yet. After a
  bank holiday that can be a false alarm. For a monthly or quarterly
  series the newest period is `NA` until all of it is in. Projections,
  which run past today, get no message. Missing values within a period
  are skipped.

- aggregation:

  How to combine the values when `frequency` is given: `"avg"` (average,
  the default), `"sum"` or `"eop"` (the last value of the period).

- cache:

  `TRUE` (the default) uses the copy on your computer if it is less than
  24 hours old. `FALSE` downloads the data again and replaces that copy.
  See
  [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md).

## Value

A data frame of class `fred_tbl` with the columns `date`, `series_id`,
`value`, `realtime_start` and `realtime_end`. The last two both hold the
date you asked for.

## Details

A date between two releases gives the series as the earlier one left it.
A date before FRED's archive of the series starts is an error;
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)
lists the dates there are.

To compare several dates, stack them:

    days <- c("2020-04-30", "2020-07-31", "2021-01-31")
    panel <- do.call(rbind, lapply(days, function(d) fred_as_of("GDP", d)))

`realtime_start` then says which date a row belongs to, and
`plot(panel)` draws a line for each.

## See also

Other vintages:
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
[`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md),
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # GDP as it looked on 1 March 2020
  gdp_2020 <- fred_as_of("GDP", "2020-03-01")
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
options(op)
# }
```
