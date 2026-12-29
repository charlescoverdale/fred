# How much does US inflation get revised?

The US has two main measures of inflation. Markets watch the consumer
price index (CPI). The Federal Reserve’s 2% target is for the price
index of personal consumption expenditures (PCE). Core versions of both
leave out food and energy.

One difference between them matters to anyone who tests a forecast or
judges a past decision: how much the figures change after they are
published. This guide measures it with FRED’s archive of past data. The
results below were downloaded on 29 December 2026.

## First published, and now

[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md)
gives the first number published for each month.
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
gives today’s. With `units = "pc1"` both are the change on a year
earlier, in percent.

``` r

library(fred)

core <- c("CPILFESL", "PCEPILFE")
first <- fred_first_release(core, from = "2005-01-01", to = "2025-12-31", units = "pc1")
now <- fred_series(core, from = "2005-01-01", to = "2025-12-31", units = "pc1")

both <- merge(first[, c("date", "series_id", "value")],
              now[, c("date", "series_id", "value")],
              by = c("date", "series_id"), suffixes = c("_first", "_now"))
both$revision <- both$value_now - both$value_first
both <- both[!is.na(both$revision), ]
aggregate(abs(revision) ~ series_id, both, function(x) c(mean = mean(x), largest = max(x)))
#>   series_id abs(revision).mean abs(revision).largest
#> 1  CPILFESL         0.02008633            0.11655000
#> 2  PCEPILFE         0.20727409            1.02708000
```

Core CPI inflation hardly changes: the first figure and today’s differ
by 0.02 percentage points on average, and never by more than 0.12. Core
PCE inflation changes by 0.21 points on average, and by up to 1.03. The
PCE figure has also been revised up more often than down (76% of
months), by 0.10 points on average.

``` r

op <- par(mfrow = c(2, 1), mar = c(2.5, 4, 2, 1), las = 1, bty = "l")
for (id in core) {
  one_series <- both[both$series_id == id, ]
  plot(one_series$date, one_series$revision, type = "l", ylim = range(both$revision),
       xlab = "", ylab = "Percentage points", col = "#1f5c99", lwd = 1.5,
       main = c(CPILFESL = "Core CPI inflation: revision since first published",
                PCEPILFE = "Core PCE inflation: revision since first published")[[id]])
  abline(h = 0, col = "grey60")
}
```

![Two line charts of the change between the first published figure for
year-on-year core inflation and today's, 2005 to 2025. For CPI the line
stays close to zero. For PCE it swings between -1.03 and +0.66
percentage points.](figure-inflation-revisions-plot-1.png)

``` r

par(op)
```

The reason is how the two are made. The Bureau of Labor Statistics does
not revise the CPI before seasonal adjustment. Once a year it works out
the seasonal factors again, which moves the months about but leaves the
change over a whole year almost as it was. The PCE index is part of the
national accounts, which the Bureau of Economic Analysis revises every
year as fuller data on spending come in.

## What the Fed could see

Four times a year Fed officials publish projections for core PCE
inflation. In 2024 they did so on 20 March, 12 June, 18 September and 18
December, according to the [Fed’s
calendar](https://www.federalreserve.gov/monetarypolicy/fomccalendars.htm).
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
gives a series as it stood on one day, so four calls, stacked, give what
officials could see at each meeting:

``` r

meetings <- c("2024-03-20", "2024-06-12", "2024-09-18", "2024-12-18")
panel <- do.call(rbind, lapply(meetings, function(day) {
  fred_as_of("PCEPILFE", day, from = "2023-01-01", units = "pc1")
}))
par(las = 1, bty = "l")
plot(panel, main = "Core PCE inflation as seen at four Fed meetings in 2024",
     ylab = "% on a year earlier")
```

![Line chart of core PCE inflation from January 2023 as it stood at each
of the four Fed projection meetings of
2024.](figure-inflation-revisions-panel-1.png)

`realtime_start` says which day a row belongs to. January 2024, as it
looked at each meeting:

``` r

january <- panel[panel$date == as.Date("2024-01-01"), c("realtime_start", "value")]
january
#> # FRED: 1 series · 4 obs · units=pc1 · as of 4 dates
#>    realtime_start   value
#> 13     2024-03-20 2.84946
#> 26     2024-06-12 2.90905
#> 42     2024-09-18 2.93885
#> 61     2024-12-18 3.06485
```

In March officials saw 2.8%. By December the figure for the same month
was 3.1%.

## When the changes come

[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)
lists the days on which a series changed. A monthly series usually
changes once a month, when a new month is added:

``` r

days <- fred_vintages("PCEPILFE")$vintage_date
tail(days, 3)
#> [1] "2026-10-29" "2026-11-25" "2026-12-23"
```

Any of those days can go into
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md).

Use growth rates (`units = "pc1"`, `"pch"` or `"pca"`) for this kind of
work. A price index in levels jumps each time its base year moves, and
that is not a revision to inflation.
