# FRED-QD quarterly database for macroeconomic research

Download FRED-QD, the quarterly companion to
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md):
about 245 US macroeconomic series, with vintages back to May 2018. It
works as
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md)
does, including vintages, transformation codes and caching, and needs no
API key.

## Usage

``` r
fred_qd(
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

A `fred_tbl`, as for
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md).
The transformation codes are in `attr(x, "fred_query")$tcode`, and
`attr(x, "fred_query")$factors` flags the series McCracken and Ng use to
estimate factors.

## Details

FRED-QD dates a quarter by its last month (`3/1/1959` is 1959 Q1). The
result dates it by its first day (`1959-01-01`), as
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
does, so the two join directly.

## References

McCracken, M. W. and Ng, S. (2020). FRED-QD: A Quarterly Database for
Macroeconomic Research. NBER Working Paper 26872.
[doi:10.3386/w26872](https://doi.org/10.3386/w26872)

## See also

Other series:
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md),
[`fred_updates()`](https://charlescoverdale.github.io/fred/reference/fred_updates.md),
[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Latest vintage, long format
  qd <- fred_qd(format = "long")

  # Stationary panel
  x <- fred_qd(transform = TRUE)
})
options(op)
# }
```
