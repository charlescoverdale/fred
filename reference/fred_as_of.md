# Fetch a series as it appeared on a given vintage date

Returns the values that were available in FRED on `date`, before any
subsequent revisions. This is the standard real-time data access
pattern. Useful for backtesting forecasting models against the data that
was actually available at the time, not the revised series we see today.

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

  Character. One or more FRED series IDs.

- date:

  Character or Date. The vintage date (`"YYYY-MM-DD"`).

- from, to:

  Optional observation date range.

- units:

  Character. Raw FRED units code. Default `"lin"` (levels). See
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
  for the codes. Growth rates use only the data of the same vintage.

- frequency, aggregation:

  Optional frequency aggregation arguments (see
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)).

- cache:

  Logical. Cache results locally for 24 hours (see the `cache` argument
  of
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)).
  Default `TRUE`.

## Value

A `fred_tbl` with columns `date`, `series_id`, `value`,
`realtime_start`, `realtime_end`. The last two both hold the vintage
date.

## Details

A date between two releases gives the series as the earlier one left it.
Dates before FRED's archive of a series begins are an error; see
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md).
Results are cached separately from the latest vintage, so
`fred_series("GDP")` and `fred_as_of("GDP", "2020-01-15")` never mix.

## See also

Other vintages:
[`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md),
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
[`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # GDP as it looked on 1 March 2020
  gdp_2020 <- fred_as_of("GDP", "2020-03-01")
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
