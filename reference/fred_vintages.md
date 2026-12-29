# List the dates on which a series changed

Each date is a day on which FRED received new or revised figures for the
series. Between two of them,
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
gives the same answer.

## Usage

``` r
fred_vintages(series_id)
```

## Arguments

- series_id:

  A single FRED series ID.

## Value

A data frame with the columns `series_id` and `vintage_date` (`Date`),
earliest first.

## Details

The first date is the start of FRED's archive of the series, which is
often long after the series itself begins: for `GDP` the figures start
in 1947 and the archive in December 1991. Some series, such as `SP500`,
have no archive, and that is an error.

## See also

Other vintages:
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md),
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
[`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md)

## Examples

``` r
# \donttest{
try({
  tail(fred_vintages("GDP"))
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
# }
```
