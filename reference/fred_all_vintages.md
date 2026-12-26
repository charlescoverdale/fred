# Fetch every vintage of a series

Returns the full revision history: one row for each value an observation
has had, with the days between which that value stood. The rows whose
`realtime_end` is `9999-12-31` are the series as it is today.

## Usage

``` r
fred_all_vintages(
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

  Character. One or more FRED series IDs.

- from, to:

  Optional observation date range.

- units:

  Character. Raw FRED units code. Default `"lin"` (levels). See
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
  for the codes. Growth rates use only the data of the same vintage.

- frequency:

  Not available here, because FRED changes frequency one vintage at a
  time. Anything but `NULL` is an error. Use
  [`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
  or
  [`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)
  with `frequency`.

- aggregation:

  Not used.

- cache:

  Logical. Cache results locally for 24 hours (see the `cache` argument
  of
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)).
  Default `TRUE`.

## Value

A `fred_tbl` with columns `date`, `series_id`, `value`, `realtime_start`
and `realtime_end`, sorted by date and then by when each value was
published.

## Details

The history starts with FRED's archive of the series (see
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)),
which is often long after the series began.

A long history can be large. FRED is slowest for `units` other than
`"lin"`, where a daily series can take several minutes. Narrow the dates
with `from` and `to`.

For levels, a change of base year counts as a new value. The whole of
`GDPC1` changed in September 2023, when it moved from 2012 to 2017
dollars. Growth rates (`units = "pch"`, `"pc1"` or `"pca"`) are not
affected.

## See also

Other vintages:
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md),
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
[`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Every value published for each quarter since 2020
  gdp_vint <- fred_all_vintages("GDP", from = "2020-01-01")
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
