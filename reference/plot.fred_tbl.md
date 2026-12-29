# Plot FRED data

Draws a line for each series, with recessions shaded in grey. It uses
R's own graphics, so you can add to it with
[`graphics::abline()`](https://rdrr.io/r/graphics/abline.html) and the
like.

## Usage

``` r
# S3 method for class 'fred_tbl'
plot(
  x,
  recessions = TRUE,
  legend = TRUE,
  col = NULL,
  type = "l",
  main = NULL,
  xlab = "",
  ylab = "value",
  ...
)
```

## Arguments

- x:

  A data frame from this package with a `date` column.

- recessions:

  `TRUE` (the default) shades recessions.

- legend:

  `TRUE` (the default) adds a legend if there are several lines, in the
  emptiest corner.

- col:

  Optional colours, one for each line.

- type:

  Type of line, as in
  [`graphics::lines()`](https://rdrr.io/r/graphics/lines.html). Default
  `"l"`.

- main, xlab, ylab:

  Title and axis labels.

- ...:

  Passed on to
  [`graphics::plot()`](https://rdrr.io/r/graphics/plot.default.html),
  such as `ylim` or `las`.

## Value

`x`, invisibly.

## Details

It takes the long or the wide result of
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md).
If results of
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
for several dates have been stacked, each date gets a line.

Recessions are shaded on the days that
[`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
flags. A gap in a series is a gap in its line, except where a quarterly
series shares a wide table with a monthly one.

## See also

Other fred_tbl methods:
[`[.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/sub-.fred_tbl.md),
[`print.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/print.fred_tbl.md),
[`summary.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/summary.fred_tbl.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  gdp <- fred_series("GDPC1", from = "2000-01-01")
  plot(gdp, main = "US real GDP", ylab = "Billions of 2017 dollars")
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
options(op)
# }
```
