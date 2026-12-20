# FRED-MD monthly database for macroeconomic research

Download FRED-MD, the monthly panel of about 125 US macroeconomic series
maintained by Michael McCracken at the Federal Reserve Bank of St.
Louis. It is the standard dataset for factor models, diffusion-index
forecasting and machine-learning forecasts of US macro aggregates. No
API key is needed: the files come from the St. Louis Fed website, not
the FRED API.
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md)
gives the quarterly companion, FRED-QD.

## Usage

``` r
fred_md(
  vintage = NULL,
  transform = FALSE,
  format = c("wide", "long"),
  cache = TRUE
)
```

## Arguments

- vintage:

  The vintage to download: a `"YYYY-MM"` string or a `Date` (only its
  year and month are used). `NULL`, the default, downloads the latest
  vintage.

- transform:

  Logical. If `TRUE`, apply each series' transformation code (see
  Details). Default `FALSE` returns the series as published.

- format:

  Character. `"wide"` (the default) returns one row per date with one
  column per series. `"long"` returns one row per `(date, series_id)`.

- cache:

  Logical. If `TRUE` (the default), a vintage once downloaded is kept
  and reused, and the list of available vintages is refreshed after 24
  hours (see `options(fred.cache_ttl = )`). Set to `FALSE` to download
  everything again.

## Value

A `fred_tbl`. In wide format, columns are `date` plus one numeric column
per series, named as in the source file. In long format, columns are
`date`, `series_id` and `value`. The transformation codes are in
`attr(x, "fred_query")$tcode`, a named integer vector.

## Details

Each monthly vintage is the database as it stood when it was published,
so a pseudo-real-time forecast can use only the data available on each
date. FRED-MD vintages go back to August 1999. Vintages from past years
are held in zip archives of 20 to 50 MB; the first request for one
downloads its archive once and keeps it in the cache.

With `transform = TRUE`, each series is made stationary using the code
the database assigns to it:

|  |  |
|----|----|
| 1 | level, \\x_t\\ |
| 2 | first difference, \\x_t - x\_{t-1}\\ |
| 3 | second difference |
| 4 | natural log, \\\log x_t\\ |
| 5 | first difference of logs |
| 6 | second difference of logs |
| 7 | first difference of the percent change, \\x_t / x\_{t-1} - x\_{t-1} / x\_{t-2}\\ |

This follows the authors' MATLAB code (`prepare_missing.m`): a series
coded 4, 5 or 6 that is ever zero or negative is returned as all `NA`,
and the first two dates are dropped. Outliers are not removed.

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
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md),
[`fred_updates()`](https://charlescoverdale.github.io/fred/reference/fred_updates.md),
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Latest vintage, as published
  md <- fred_md()

  # Stationary panel, ready for a factor model
  x <- fred_md(transform = TRUE)

  # Transformation codes
  head(attr(md, "fred_query")$tcode)
})
#>             RPI         W875RX1 DPCERA3M086SBEA       CMRMTSPLx         RETAILx 
#>               5               5               5               5               5 
#>          INDPRO 
#>               5 
options(op)
# }
```
