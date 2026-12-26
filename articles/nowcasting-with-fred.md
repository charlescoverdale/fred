# Testing a GDP nowcast on the data of the day

The first estimate of US GDP comes out about four weeks after a quarter
ends. Figures for jobs, factory output and shop sales come out sooner,
so forecasters use them to estimate GDP in advance: a nowcast.

A fair test of a nowcast uses only the data there were on the day.
Today’s figures for a quarter ten years ago have been revised many
times, and nobody had them then. This guide runs that test for every
quarter since 2005, and then checks how much it matters. The results
below were downloaded on 26 December 2026.

## The figures to forecast

The target is growth as first announced, at an annual rate.
`realtime_start` is the day of the announcement.

``` r

library(fred)

announced <- fred_first_release("GDPC1", from = "2005-01-01", to = "2025-12-31",
                                units = "pca")
tail(announced, 3)
#> # FRED: 1 series · 3 obs · units=pca · first release
#>          date series_id   value realtime_start realtime_end
#> 82 2025-04-01     GDPC1 2.96825     2025-07-30   2025-08-27
#> 83 2025-07-01     GDPC1 4.34278     2025-12-23   2026-01-21
#> 84 2025-10-01     GDPC1 1.42254     2026-02-20   2026-03-12
```

## The data on the day before

Three monthly indicators, and GDP up to the previous quarter, as they
all stood the day before each announcement:

``` r

indicators <- c("PAYEMS",   # jobs, from the survey of employers
                "INDPRO",   # industrial production
                "RSAFS")    # retail and food service sales
eve <- announced$realtime_start - 1
panel <- fred_real_time_panel(c("GDPC1", indicators), vintages = eve, from = "1992-01-01")
nrow(panel)
#> [1] 79303
```

That is 84 complete snapshots of four series.

## The nowcast

The model is a bridge equation. Average each indicator over the quarter,
take its growth, and regress GDP growth on the three. The data end with
the quarter to be forecast, for which there are indicators but no GDP.

``` r

growth <- function(x) c(NA, 400 * diff(log(x)))    # % at an annual rate

quarters <- function(snapshot) {
  # GDP is quarterly already, so averaging leaves it as it is
  q <- fred_aggregate(snapshot[, c("date", "series_id", "value")], by = "quarter")
  out <- data.frame(date = sort(unique(q$date)))
  for (id in unique(q$series_id)) {
    one <- q[q$series_id == id, ]
    out[[id]] <- growth(one$value[match(out$date, one$date)])
  }
  out
}

nowcast <- function(data, quarter) {
  fit <- lm(GDPC1 ~ PAYEMS + INDPRO + RSAFS, data = data[data$date < quarter, ])
  unname(predict(fit, data[data$date == quarter, ]))
}
```

For each quarter, estimate the model on the snapshot from the day before
the announcement and forecast the announcement:

``` r

test <- data.frame(date = announced$date, announced = announced$value)
test$real_time <- vapply(seq_along(eve), function(i) {
  nowcast(quarters(panel[panel$vintage_date == eve[i], ]), announced$date[i])
}, numeric(1))

# Two simple forecasts to beat: the previous quarter, and the average so far
test$previous <- vapply(seq_along(eve), function(i) {
  g <- quarters(panel[panel$vintage_date == eve[i], ])$GDPC1
  tail(g[!is.na(g)], 1)
}, numeric(1))
test$average <- vapply(seq_along(eve), function(i) {
  mean(quarters(panel[panel$vintage_date == eve[i], ])$GDPC1, na.rm = TRUE)
}, numeric(1))
```

Growth swung by more than 30% in 2020, and those four quarters would
drown the rest, so they are left out of the scores. The error is the
root mean square, in percentage points:

``` r

rmse <- function(error) round(sqrt(mean(error^2)), 2)
usual <- format(test$date, "%Y") != "2020"
with(test[usual, ], c(real_time = rmse(real_time - announced),
                      average   = rmse(average - announced),
                      previous  = rmse(previous - announced)))
#> real_time   average  previous 
#>      1.62      2.05      2.29
```

``` r

shown <- test
shown[!usual, -1] <- NA
plot(shown$date, shown$announced, type = "l", lwd = 1.5, las = 1, xlab = "",
     ylim = range(shown[, c("announced", "real_time")], na.rm = TRUE),
     ylab = "% at an annual rate", main = "US GDP growth: announced, and nowcast the day before")
lines(shown$date, shown$real_time, col = "#c4442f", lwd = 1.5)
abline(h = 0, col = "grey60")
legend("bottomright", c("First announced", "Real-time nowcast"),
       col = c("black", "#c4442f"), lwd = 1.5, bty = "n")
```

![Line chart of US real GDP growth as first announced since 2005, and
the real-time nowcast made the day before, with 2020 left
out.](figure-nowcasting-with-fred-plot-1.png)

## Does it matter to use the data of the day?

The usual shortcut is to run the same test on today’s data:

``` r

today <- quarters(fred_series(c("GDPC1", indicators), from = "1992-01-01"))
test$hindsight <- vapply(test$date, function(d) nowcast(today, d), numeric(1))
test$latest <- today$GDPC1[match(test$date, today$date)]

with(test[usual, ], c(real_time = rmse(real_time - announced),
                      hindsight = rmse(hindsight - latest)))
#> real_time hindsight 
#>      1.62      1.79
```

For this model the shortcut does not flatter. It gives an error of 1.79
points, against 1.62 in real time. A likely reason is that today’s GDP
figures include tax and annual survey data that came in later, and that
monthly indicators say little about.

What the shortcut does hide is which number is being forecast. The first
estimate and today’s figure for the same quarter differ by 1.36 points
(root mean square), which is not much less than the nowcast’s own error.
Say which of the two a forecast is for.

Other models and samples can give the opposite result, which is the
reason to run the test and not assume the answer.

## Taking it further

- The [nowcast](https://github.com/charlescoverdale/nowcast) package has
  bridge equations and tests of forecast accuracy ready to use.
- `fred_md(vintage = "2020-04")` gives about 125 monthly series as they
  stood in one month, and needs no API key.
- Save `fred_manifest(panel = panel)` with the code: it holds the
  vintage dates and a hash of the data.
