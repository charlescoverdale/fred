# List the dates on which a release came out

FRED groups series into releases: Gross Domestic Product is number 53,
and the Consumer Price Index number 10. This gives the days on which
each came out, as FRED lists them. Dates still to come are not included.
A few are not days of publication: for GDP, FRED lists 13 December 2003,
a Saturday.

## Usage

``` r
fred_release_dates(release_id)
```

## Arguments

- release_id:

  The number of a release, such as `53`.

## Value

A data frame of class `fred_tbl` with the columns `release_id` (integer)
and `date` (`Date`), earliest first.

## Details

To find the number of a release, start from one of its series:

    fred_request("series/release", series_id = "GDP")$releases[[1]]$id

## See also

Other vintages:
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md),
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)

## Examples

``` r
# \donttest{
try({
  # When GDP came out
  tail(fred_release_dates(53))
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
# }
```
