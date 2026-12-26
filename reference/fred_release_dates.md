# Get release dates

Returns the past dates on which data for a release were published.
Useful for understanding the data calendar and when revisions occurred.
Dates still to come are not included.

## Usage

``` r
fred_release_dates(release_id)
```

## Arguments

- release_id:

  Integer. The release ID, as in
  [`fred_releases()`](https://charlescoverdale.github.io/fred/reference/fred_releases.md).

## Value

A data frame with columns `release_id` and `date` (a `Date`), earliest
first.

## See also

Other releases:
[`fred_release_series()`](https://charlescoverdale.github.io/fred/reference/fred_release_series.md),
[`fred_releases()`](https://charlescoverdale.github.io/fred/reference/fred_releases.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  fred_release_dates(53)
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
