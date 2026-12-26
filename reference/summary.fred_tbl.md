# Summary method for fred_tbl

Prints query metadata, dimensions, date range (when present), and value
range (when present), and returns the standard `summary.data.frame`.

## Usage

``` r
# S3 method for class 'fred_tbl'
summary(object, ...)
```

## Arguments

- object:

  A `fred_tbl`.

- ...:

  Passed to the underlying `summary.data.frame` method.

## Value

The standard data frame summary, invisibly.
[`print()`](https://rdrr.io/r/base/print.html) it to see quartiles for
each column.
