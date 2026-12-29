# Summarise FRED data

Prints the series, the size of the table and the range of its dates and
values.

## Usage

``` r
# S3 method for class 'fred_tbl'
summary(object, ...)
```

## Arguments

- object:

  A data frame from this package.

- ...:

  Passed on to
  [`summary.data.frame()`](https://rdrr.io/r/base/summary.html).

## Value

R's usual summary of a data frame, invisibly.
[`print()`](https://rdrr.io/r/base/print.html) it to see the quartiles
of each column.

## See also

Other fred_tbl methods:
[`[.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/sub-.fred_tbl.md),
[`plot.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/plot.fred_tbl.md),
[`print.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/print.fred_tbl.md)
