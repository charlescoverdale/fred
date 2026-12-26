# List series in a release

Returns the series belonging to a given release. Some releases have
thousands: Gross Domestic Product (53) has more than 12,000.

## Usage

``` r
fred_release_series(release_id, limit = Inf)
```

## Arguments

- release_id:

  Integer. The release ID, as in
  [`fred_releases()`](https://charlescoverdale.github.io/fred/reference/fred_releases.md).

- limit:

  Maximum number of results to return, in order of series ID. Default
  `Inf`: every series, however many pages FRED needs.

## Value

A data frame of series metadata, one row per series, with the columns of
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md).

## See also

Other releases:
[`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md),
[`fred_releases()`](https://charlescoverdale.github.io/fred/reference/fred_releases.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # G.19 Consumer Credit release
  fred_release_series(14)
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
