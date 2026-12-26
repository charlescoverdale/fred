# How much does US inflation get revised?

The US has two main measures of inflation. Markets watch the consumer
price index (CPI). The Federal Reserve’s 2% target is for the price
index of personal consumption expenditures (PCE). Core versions of both
leave out food and energy.

One difference between them matters to anyone who tests a forecast or
judges a past decision: how much the figures change after they are
published. This guide measures it with FRED’s archive of past data. The
results below were downloaded on 26 December 2026.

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

op <- par(mfrow = c(2, 1), mar = c(2.5, 4, 2, 1), las = 1)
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
inflation.
[`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)
gives the data as they stood on each of those days in 2024:

``` r

meetings <- fred_fomc_dates(year = 2024, sep_only = TRUE)
panel <- fred_real_time_panel("PCEPILFE", vintages = meetings$date,
                              from = "2023-01-01", units = "pc1")
plot(panel, main = "Core PCE inflation as seen at four Fed meetings in 2024",
     ylab = "% on a year earlier")
```

![Line chart of core PCE inflation from January 2023 as it stood at each
of the four Fed projection meetings of
2024.](figure-inflation-revisions-panel-1.png)

`vintage_date` says which day a row belongs to. January 2024, as it
looked at each meeting:

``` r

january <- panel[panel$date == as.Date("2024-01-01"), c("vintage_date", "value")]
january
#> # FRED: 1 series · 4 obs · units=pc1 · 4 vintages
#>    vintage_date   value
#> 13   2024-03-20 2.84946
#> 26   2024-06-12 2.90905
#> 42   2024-09-18 2.93885
#> 61   2024-12-18 3.06485
```

In March officials saw 2.8%. By December the figure for the same month
was 3.1%.

## Each month’s history

[`fred_vintage_revisions()`](https://charlescoverdale.github.io/fred/reference/fred_vintage_revisions.md)
sums up the history of each observation: how many values it has had, the
first and the latest, and the days between them.

``` r

history <- fred_vintage_revisions("PCEPILFE", from = "2021-01-01", to = "2021-12-31",
                                  units = "pc1")
history[, c("date", "n_vintages", "first_value", "final_value", "revision_total")]
#> # FRED: 1 series · 12 obs · units=pc1
#>          date n_vintages first_value final_value revision_total
#> 1  2021-01-01         11     1.52812     1.58937        0.06125
#> 2  2021-02-01          9     1.41353     1.64644        0.23291
#> 3  2021-03-01          9     1.83253     2.13415        0.30162
#> 4  2021-04-01         10     3.06240     3.06828        0.00588
#> 5  2021-05-01          9     3.39320     3.43576        0.04256
#> 6  2021-06-01          8     3.54037     3.78425        0.24388
#> 7  2021-07-01         10     3.61764     3.84421        0.22657
#> 8  2021-08-01          9     3.62197     3.89290        0.27093
#> 9  2021-09-01          8     3.64055     3.92562        0.28507
#> 10 2021-10-01         10     4.12487     4.37127        0.24640
#> 11 2021-11-01          9     4.67521     4.79712        0.12191
#> 12 2021-12-01          8     4.85004     5.08423        0.23419
```

`n_vintages` counts the values an observation has had, not the
publications: a release that left it alone is not counted. The latest
value is only final until the next revision.

Use growth rates (`units = "pc1"`, `"pch"` or `"pca"`) for this. A price
index in levels jumps each time its base year moves, and that is not a
revision to inflation.

## Citing a vintage

``` r

fred_cite_series("PCEPILFE", vintage_date = "2024-12-18", format = "text")
#> [1] "Federal Reserve Bank of St. Louis. (2024). Personal Consumption Expenditures Excluding Food and Energy (Chain-Type Price Index) [PCEPILFE]. ALFRED, Federal Reserve Bank of St. Louis, vintage of 18 December 2024. https://alfred.stlouisfed.org/series?seid=PCEPILFE. Accessed 26 December 2026."
```

## Next

- [`vignette("nowcasting-with-fred")`](https://charlescoverdale.github.io/fred/articles/nowcasting-with-fred.md):
  testing a forecast on the data there were at the time.
