# Working with several series at once

How to fetch several series, put them on the same frequency, and plot
them. The results below were downloaded on 26 December 2026.

## One call, several series

``` r

library(fred)

panel <- fred_series(c("GDPC1", "UNRATE", "CPIAUCSL"), from = "2000-01-01")
head(panel, 3)
#> # FRED: 1 series · 3 obs
#>         date series_id    value
#> 1 2000-01-01     GDPC1 13878.15
#> 2 2000-04-01     GDPC1 14130.91
#> 3 2000-07-01     GDPC1 14145.31
table(panel$series_id)
#> 
#> CPIAUCSL    GDPC1   UNRATE 
#>      323      107      323
```

The long format has a row for each value, one series after another. If
FRED does not have one of the series, the call stops and says which.

With `transform`, FRED does the arithmetic. It applies to every series
in the call:

``` r

growth <- fred_series(c("GDPC1", "CPIAUCSL"), from = "2000-01-01",
                      transform = "yoy_pct")
plot(growth, main = "US real GDP growth and CPI inflation", ylab = "% on a year earlier")
```

![Line chart of US real GDP growth and CPI inflation since 2000, in
percent on a year earlier, with recessions
shaded.](figure-multi-series-workflows-growth-1.png)

## Series of different frequencies

In the wide format each date has one row. GDP is quarterly and
unemployment monthly, so two months in three have no GDP:

``` r

mixed <- fred_series(c("GDPC1", "UNRATE"), from = "2025-01-01", format = "wide")
head(mixed, 5)
#> # FRED: 2 series · 5 obs
#>         date    GDPC1 UNRATE
#> 1 2025-01-01 23650.21    4.0
#> 2 2025-02-01       NA    4.2
#> 3 2025-03-01       NA    4.2
#> 4 2025-04-01 23884.56    4.2
#> 5 2025-05-01       NA    4.3
```

To compare them, move both to the lower frequency. FRED can do it:

``` r

quarterly <- fred_series(c("GDPC1", "UNRATE"), from = "2025-01-01",
                         frequency = "q", format = "wide")
head(quarterly, 4)
#> # FRED: 2 series · 4 obs · freq=q
#>         date    GDPC1 UNRATE
#> 1 2025-01-01 23650.21    4.1
#> 2 2025-04-01 23884.56    4.2
#> 3 2025-07-01 24112.97    4.3
#> 4 2025-10-01 24125.48    4.5
```

or
[`fred_aggregate()`](https://charlescoverdale.github.io/fred/reference/fred_aggregate.md)
can, on data you already have:

``` r

monthly <- fred_series("UNRATE", from = "2025-01-01")
head(fred_aggregate(monthly, fun = "mean", by = "quarter"), 4)
#> # FRED: 1 series · 4 obs · mean by quarter
#>         date series_id    value
#> 1 2025-01-01    UNRATE 4.133333
#> 2 2025-04-01    UNRATE 4.200000
#> 3 2025-07-01    UNRATE 4.333333
#> 4 2025-10-01    UNRATE 4.450000
```

FRED rounds its averages to the precision of the series, and this
function does not. The two also differ on a quarter that is not
complete: FRED leaves it missing, and
[`fred_aggregate()`](https://charlescoverdale.github.io/fred/reference/fred_aggregate.md)
averages the months there are.

Going the other way, `fred_interpolate(by = "month")` turns a quarterly
series into a monthly one by drawing a straight line between the values.
Those months are estimates, not data.

## Wide data for a regression or a scatter plot

Monthly changes in unemployment and participation since 2000, leaving
out 2020:

``` r

wide <- fred_series(c("UNRATE", "CIVPART"), from = "2000-01-01",
                    transform = "change", format = "wide")
wide <- wide[format(wide$date, "%Y") != "2020", ]
round(coef(lm(UNRATE ~ CIVPART, data = wide)), 2)
#> (Intercept)     CIVPART 
#>       -0.01        0.19
```

In a month when participation rises by a point, unemployment rises by
0.19 points on average. One reason is that people who start to look for
work count as unemployed until they find it.

## Plots

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) takes long or
wide data and shades recessions. `recessions = FALSE` leaves the shading
out, and `col` sets the colours:

``` r

labour <- fred_series(c("CIVPART", "EMRATIO"), from = "2000-01-01", format = "wide")
plot(labour, main = "Participation and employment", ylab = "% of adults",
     col = c("#1f5c99", "#c4442f"))
```

![Line chart of the US participation rate and the share of adults in
work since 2000, in percent, with recessions
shaded.](figure-multi-series-workflows-labour-plot-1.png)

## Next

- [`vignette("inflation-revisions")`](https://charlescoverdale.github.io/fred/articles/inflation-revisions.md):
  how much inflation figures change after they are published.
- [`vignette("nowcasting-with-fred")`](https://charlescoverdale.github.io/fred/articles/nowcasting-with-fred.md):
  testing a forecast on the data there were at the time.
