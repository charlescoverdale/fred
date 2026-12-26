# Fill missing values in a FRED series, or move it to a higher frequency

Fills `NA` values in the `value` column (long format) or in numeric
columns (wide format). Two methods are supported:
last-observation-carry-forward (`"locf"`) and linear interpolation
between adjacent observed values (`"linear"`). With `by`, rows are first
added for the periods in between, so a quarterly series becomes a
monthly one.

## Usage

``` r
fred_interpolate(data, method = c("locf", "linear"), by = NULL)
```

## Arguments

- data:

  A `fred_tbl` or `data.frame` with a `date` column.

- method:

  Character. `"locf"` (default) carries the last observed value forward.
  `"linear"` does linear interpolation between adjacent non-`NA` values.

- by:

  Character. Optional higher frequency to add rows for: `"day"`,
  `"week"` (Mondays), `"month"` or `"quarter"`. `NULL` (the default)
  fills only the rows already there.

## Value

A `fred_tbl` with interior `NA`s filled (see the boundary note above),
sorted by series and date. In rows added by `by`, columns other than the
date, the series, the vintage and the values are `NA`.

## Details

Linear interpolation goes by date: a value a third of the way between
two observations gets a third of the change, however many rows lie
between.

Boundary behaviour: with `method = "locf"`, leading `NA`s remain `NA`
because there is no prior observation to carry forward. With
`method = "linear"`, neither leading nor trailing `NA`s are filled,
because that would be extrapolation.

With `by`, rows run from the first to the last observation date of each
series, so quarterly data ending with the third quarter, dated 1 July,
stop at July. FRED dates a quarter by its first day; an average for the
quarter belongs in the middle of it, so monthly values made this way run
about a month early. Filled values are estimates, not data.

## See also

Other utilities:
[`fred_aggregate()`](https://charlescoverdale.github.io/fred/reference/fred_aggregate.md),
[`fred_event_window()`](https://charlescoverdale.github.io/fred/reference/fred_event_window.md)

## Examples

``` r
# Synthetic example: fill interior NAs
d <- seq(as.Date("2024-01-01"), by = "month", length.out = 6L)
df <- data.frame(date = d, series_id = "X",
                 value = c(NA, 2, NA, NA, 5, NA))
fred_interpolate(df, method = "locf")
#> # FRED: 6 rows
#>         date series_id value
#> 1 2024-01-01         X    NA
#> 2 2024-02-01         X     2
#> 3 2024-03-01         X     2
#> 4 2024-04-01         X     2
#> 5 2024-05-01         X     5
#> 6 2024-06-01         X     5
fred_interpolate(df, method = "linear")
#> # FRED: 6 rows
#>         date series_id    value
#> 1 2024-01-01         X       NA
#> 2 2024-02-01         X 2.000000
#> 3 2024-03-01         X 2.966667
#> 4 2024-04-01         X 4.000000
#> 5 2024-05-01         X 5.000000
#> 6 2024-06-01         X       NA

# Quarterly to monthly
q <- data.frame(date = as.Date(c("2024-01-01", "2024-04-01")),
                series_id = "Q", value = c(100, 109))
fred_interpolate(q, method = "linear", by = "month")
#> # FRED: 4 rows
#>         date series_id    value
#> 1 2024-01-01         Q 100.0000
#> 2 2024-02-01         Q 103.0659
#> 3 2024-03-01         Q 105.9341
#> 4 2024-04-01         Q 109.0000

# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Needs an API key
  gdp <- fred_series("GDPC1", from = "2020-01-01")
  gdp_monthly <- fred_interpolate(gdp, method = "linear", by = "month")
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
