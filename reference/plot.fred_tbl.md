# Plot a fred_tbl

Time-series plot for a `fred_tbl`. Detects long or wide format, draws
one line per series, and optionally shades NBER recession periods. Uses
base graphics so no extra dependencies are pulled in.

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

  A `fred_tbl`.

- recessions:

  Logical. If `TRUE` (default), shade NBER recession periods that
  overlap the plotted date range.

- legend:

  Logical. If `TRUE` (default) and there are multiple series, add a
  top-left legend.

- col:

  Character. Optional vector of colours, one per series. Default uses a
  fixed six-colour qualitative palette, or HCL colours for \>6 series.

- type:

  Character. Plot type, passed to
  [`graphics::lines()`](https://rdrr.io/r/graphics/lines.html). Default
  `"l"` (line).

- main, xlab, ylab:

  Plot labels. Sensible defaults are inferred.

- ...:

  Other arguments passed to the initial
  [`graphics::plot()`](https://rdrr.io/r/graphics/plot.default.html)
  call.

## Value

`x`, invisibly.

## Details

For long-format input (`date`, `series_id`, `value`), one line per
`series_id`, or one per series and vintage for the result of
[`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md).
For wide-format input (`date` plus one numeric column per series), one
line per numeric column. The result of
[`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md)
has many values for each date, so it cannot be drawn as it is.

Recessions are shaded from the end of the peak month to the end of the
trough month, the days that
[`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
flags. Series with missing values in between are drawn with gaps, except
where a series of lower frequency shares a wide table with one of higher
frequency.

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Needs an API key
  gdp <- fred_series("GDPC1", from = "2000-01-01")
  plot(gdp)

  panel <- fred_series(c("UNRATE", "CIVPART"), from = "2000-01-01",
                       format = "wide")
  plot(panel)
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
