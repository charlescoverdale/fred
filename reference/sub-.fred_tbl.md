# Take part of a FRED table

Works as for any data frame, and keeps the line on top that says what
the table holds.

## Usage

``` r
# S3 method for class 'fred_tbl'
x[i, j, ..., drop = TRUE]
```

## Arguments

- x:

  A data frame from this package.

- i, j:

  Rows and columns.

- ...:

  Passed on to `[.data.frame`.

- drop:

  As for any data frame: `TRUE`, the default, turns a single column into
  a vector.

## Value

A data frame of class `fred_tbl`, or a vector.

## See also

Other fred_tbl methods:
[`plot.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/plot.fred_tbl.md),
[`print.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/print.fred_tbl.md),
[`summary.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/summary.fred_tbl.md)
