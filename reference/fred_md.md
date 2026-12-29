# FRED-MD: about 125 monthly US series in one table

FRED-MD is a table of about 125 monthly US series, from industrial
production to share prices, chosen by Michael McCracken and Serena Ng
for research on the whole economy and kept up to date by the St. Louis
Fed.
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md)
gives FRED-QD, the quarterly one. Neither needs an API key.

## Usage

``` r
fred_md(
  vintage = NULL,
  transform = FALSE,
  format = c("wide", "long"),
  cache = TRUE
)
```

## Source

[FRED
Databases](https://www.stlouisfed.org/research/economists/mccracken/fred-databases),
Federal Reserve Bank of St. Louis.

## Arguments

- vintage:

  The vintage to download: a `"YYYY-MM"` string or a `Date`, of which
  only the year and month count. `NULL`, the default, is the latest.

- transform:

  `TRUE` applies the codes. `FALSE`, the default, gives the series as
  published.

- format:

  `"wide"` (the default) gives a row for each date and a column for each
  series. `"long"` gives a row for each date and series.

- cache:

  `TRUE` (the default) keeps each vintage once it is downloaded, and
  looks for a new one once a day. `FALSE` downloads again and replaces
  the saved copy. See
  [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md).

## Value

A data frame of class `fred_tbl`. Wide: `date` and a numeric column for
each series, named as in the source file. Long: `date`, `series_id` and
`value`. The codes are in `attr(x, "fred_query")$tcode`, a named integer
vector, and the vintage is in `attr(x, "fred_query")$vintage`.

## Details

A new version, called a vintage, comes out each month, and old ones stay
available back to August 1999. So a forecast can be tested on the
figures there were at the time. Vintages from past years are in zip
archives of 20 to 50 MB. The first request for one downloads its archive
and keeps it.

Most statistical methods need series that do not trend. The database
gives each series a code that says how to change it, and
`transform = TRUE` applies them:

|      |                                     |
|------|-------------------------------------|
| Code | The series becomes                  |
| 1    | Itself                              |
| 2    | Its change                          |
| 3    | The change of its change            |
| 4    | Its natural log                     |
| 5    | The change of its log               |
| 6    | The change of the change of its log |
| 7    | The change of its percent change    |

This follows the authors' own code: the first two dates are dropped, and
a series coded 4, 5 or 6 that is ever zero or negative becomes `NA`
throughout. Their code also removes outliers. This function does not.

## References

McCracken, M. W. and Ng, S. (2016). FRED-MD: A Monthly Database for
Macroeconomic Research. *Journal of Business & Economic Statistics*,
34(4), 574-589.
[doi:10.1080/07350015.2015.1086655](https://doi.org/10.1080/07350015.2015.1086655)

## See also

Other series:
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md),
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # The latest vintage, as published
  md <- fred_md()

  # Changed by the codes, ready for a factor model
  x <- fred_md(transform = TRUE)

  # The codes
  head(attr(md, "fred_query")$tcode)
})
#>             RPI         W875RX1 DPCERA3M086SBEA       CMRMTSPLx         RETAILx 
#>               5               5               5               5               5 
#>          INDPRO 
#>               5 
options(op)
# }
```
