# Describe a FRED series

Gives the title, units, frequency, dates and notes of a series.

## Usage

``` r
fred_info(series_id)
```

## Arguments

- series_id:

  A single FRED series ID.

## Value

A data frame with one row and the columns `id`, `realtime_start`,
`realtime_end`, `title`, `observation_start`, `observation_end`,
`frequency`, `frequency_short`, `units`, `units_short`,
`seasonal_adjustment`, `seasonal_adjustment_short`, `last_updated` (a
time, US Central), `popularity` (0 to 100) and `notes`, which is `NA` if
FRED has none.

## See also

Other series:
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md),
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)

## Examples

``` r
# \donttest{
try({
  info <- fred_info("GDPC1")
  info$title
  info$units
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
# }
```
