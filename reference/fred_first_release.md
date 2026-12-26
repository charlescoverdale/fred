# Fetch the first-release ("real-time") version of a series

Returns the first value published for each observation date, with no
subsequent revisions. Useful when you want a clean comparison between
what policymakers saw at the time versus what the data look like after
revisions.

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
and `realtime_end`: the days on which that first value was published and
last stood (`9999-12-31` if it still stands).

## Details

FRED's archive of a series often starts long after the series does: for
real GDP the data begin in 1947, the archive in December 1991. For
observations published before the archive starts, the first release is
not known. They are returned as they stood on the archive's first day,
with a warning that says how many there are. Set `from` to leave them
out.

With `units` other than `"lin"`, each value is the growth rate (or other
transformation) computed from the vintage in which the observation first
appeared, as it was reported on the day.

## See also

Other vintages:
[`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md),
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md),
[`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Initial-release GDP, never revised
  gdp_first <- fred_first_release("GDP", from = "2018-01-01")

  # Real GDP growth as first announced, at an annual rate
  growth_first <- fred_first_release("GDPC1", from = "2018-01-01",
                                     units = "pca")
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
