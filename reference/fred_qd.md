# FRED-QD: about 245 quarterly US series in one table

FRED-QD is the quarterly companion of
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
with vintages back to May 2018. It works the same way: see there for
vintages and codes. It needs no API key.

## Usage

``` r
fred_qd(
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

As for
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md).
`attr(x, "fred_query")$factors` is 1 for the series that Stock and
Watson (2012) used to estimate factors, and 0 for the rest.

## Details

The file dates a quarter by its last month, so that `3/1/1959` is the
first quarter of 1959. The result dates it by its first day,
`1959-01-01`, as
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
does, so the two can be joined.

## References

McCracken, M. W. and Ng, S. (2020). FRED-QD: A Quarterly Database for
Macroeconomic Research. NBER Working Paper 26872.
[doi:10.3386/w26872](https://doi.org/10.3386/w26872)

Stock, J. H. and Watson, M. W. (2012). Disentangling the Channels of the
2007-2009 Recession. NBER Working Paper 18094.
[doi:10.3386/w18094](https://doi.org/10.3386/w18094)

## See also

Other series:
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  qd <- fred_qd(format = "long")
  x <- fred_qd(transform = TRUE)
})
options(op)
# }
```
