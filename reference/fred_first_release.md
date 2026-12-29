# Get the first figure published for each date

The first number ever published for each observation, before any
revision, and the day it came out. Set it beside
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md),
which gives today's figures, to see how much a series is revised.

## Usage

``` r
fred_first_release(
  series_id,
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

- frequency, aggregation:

  Not available here, because FRED cannot change the frequency of first
  figures. Anything but `NULL` for `frequency` is an error.

- cache:

  `TRUE` (the default) uses the copy on your computer if it is less than
  24 hours old. `FALSE` downloads the data again and replaces that copy.
  See
  [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md).

## Value

A data frame of class `fred_tbl` with the columns `date`, `series_id`,
`value`, `realtime_start` and `realtime_end`: the day the first figure
came out, and the last day it stood (`9999-12-31` if it still does).

## Details

FRED's archive of a series often starts long after the series does. For
observations published before that, the first figure is not known. They
are returned as they first appear in the archive, with a warning that
says how many there are. Set `from` to leave them out.

With `units` such as `"pca"`, each value is the growth rate from the
figures of that day. It is worked out here, with FRED's own formulas and
rounding.

Levels change when a series moves to a new base year: compare growth
rates, not levels, over a long period.

## See also

Other vintages:
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md),
[`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md),
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Real GDP growth as first announced, at an annual rate
  first <- fred_first_release("GDPC1", from = "2018-01-01", units = "pca")
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
options(op)
# }
```
