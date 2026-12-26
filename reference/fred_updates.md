# List recently updated FRED series

Returns the series that FRED updated or revised most recently, latest
first.

## Usage

``` r
fred_updates(limit = 100L)
```

## Arguments

- limit:

  Maximum number of results. Default 100, maximum 1000. FRED's list
  changes as it is read, so more than one page would repeat some series
  and miss others.

## Value

A data frame of series metadata, with the columns of
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md).
`last_updated` is a time, US Central.

## See also

Other series:
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md),
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md),
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  fred_updates()
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
