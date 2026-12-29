# Print FRED data

Prints a line that says what the table holds, such as the number of
series and the transformation, and then the table. A table with more
than 20 columns, such as FRED-MD, shows only its first 8 columns and 10
rows.

## Usage

``` r
# S3 method for class 'fred_tbl'
print(x, ...)
```

## Arguments

- x:

  A data frame from this package.

- ...:

  Passed on to
  [`print.data.frame()`](https://rdrr.io/r/base/print.dataframe.html).

## Value

`x`, invisibly.

## See also

Other fred_tbl methods:
[`[.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/sub-.fred_tbl.md),
[`plot.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/plot.fred_tbl.md),
[`summary.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/summary.fred_tbl.md)
