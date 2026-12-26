# Getting started with fred

fred brings data from [FRED](https://fred.stlouisfed.org/), the
St. Louis Fed’s database of about 850,000 economic series, into R as
data frames.

The results below were downloaded on 26 December 2026. Yours will be
newer.

## An API key

FRED needs a free key. Request one at
<https://fredaccount.stlouisfed.org/apikeys>, add this line to your
`~/.Renviron` file (open it with `file.edit("~/.Renviron")`), and
restart R:

    FRED_API_KEY=your_key_here

`fred_set_key("your_key_here")` does the same for the current session
only. It writes nothing to disk.

## Your first series

Every series has a short ID. Real GDP is `GDPC1`, the unemployment rate
is `UNRATE`, and headline CPI is `CPIAUCSL`.

``` r

library(fred)

gdp <- fred_series("GDPC1", from = "2015-01-01")
tail(gdp, 4)
#> # FRED: 1 series · 4 obs
#>          date series_id    value
#> 44 2025-10-01     GDPC1 24125.48
#> 45 2026-01-01     GDPC1 24274.38
#> 46 2026-04-01     GDPC1 24408.01
#> 47 2026-07-01     GDPC1 24663.36
```

The result is a data frame with a line on top that says what it holds.
FRED dates a quarter by its first day, so `2026-07-01` is the third
quarter of 2026. Values that FRED marks as missing are `NA`.

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws it, with
recessions shaded:

``` r

plot(gdp, main = "US real GDP", ylab = "Billions of chained 2017 dollars")
```

![Line chart of US real GDP since 2015, in billions of chained 2017
dollars, with the 2020 recession shaded.](figure-fred-gdp-plot-1.png)

[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md)
gives the title, units and notes of any series:

``` r

info <- fred_info("GDPC1")
c(info$title, info$units, info$seasonal_adjustment)
#> [1] "Real Gross Domestic Product"      "Billions of Chained 2017 Dollars"
#> [3] "Seasonally Adjusted Annual Rate"
```

## Growth rates and other frequencies

FRED can transform a series before sending it. Year-on-year CPI
inflation:

``` r

inflation <- fred_series(c("CPIAUCSL", "CPILFESL"), from = "2019-01-01",
                         transform = "yoy_pct", format = "wide")
plot(inflation, main = "US CPI inflation", ylab = "% on a year earlier")
```

![Line chart of US headline and core CPI inflation since 2019, in
percent.](figure-fred-inflation-1.png)

`CPILFESL` leaves out food and energy. `format = "wide"` gives a column
for each series, `format = "long"` (the default) a row for each value.
The break in the lines is October 2025: the government was shut down, no
CPI was published for the month, and so there is no change on a year
earlier for it or for October 2026.

It can also move a series to a lower frequency. The 10-year Treasury
yield is daily; this is its average for each month:

``` r

yields <- fred_series("DGS10", from = "2026-01-01", frequency = "m")
tail(yields, 3)
#> # FRED: 1 series · 3 obs · freq=m
#>          date series_id value
#> 10 2026-10-01     DGS10  5.13
#> 11 2026-11-01     DGS10  4.97
#> 12 2026-12-01     DGS10    NA
```

FRED gives no average for a month that is not over.

[`?fred_series`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
lists the transformations and frequencies.

## Finding a series

About 50 popular series are in a catalogue that works offline:

``` r

fred_catalogue(category = "Interest Rates")[, c("id", "title", "frequency", "units")]
#> # FRED: catalogue · 8 rows
#>             id
#> 1     FEDFUNDS
#> 2          DFF
#> 3       DGS3MO
#> 4         DGS2
#> 5        DGS10
#> 6        DGS30
#> 7       T10Y2Y
#> 8 MORTGAGE30US
#>                                                                                                  title
#> 1                                                                         Federal Funds Effective Rate
#> 2                                                                         Federal Funds Effective Rate
#> 3 Market Yield on U.S. Treasury Securities at 3-Month Constant Maturity, Quoted on an Investment Basis
#> 4  Market Yield on U.S. Treasury Securities at 2-Year Constant Maturity, Quoted on an Investment Basis
#> 5 Market Yield on U.S. Treasury Securities at 10-Year Constant Maturity, Quoted on an Investment Basis
#> 6 Market Yield on U.S. Treasury Securities at 30-Year Constant Maturity, Quoted on an Investment Basis
#> 7                           10-Year Treasury Constant Maturity Minus 2-Year Treasury Constant Maturity
#> 8                                             30-Year Fixed Rate Mortgage Average in the United States
#>   frequency   units
#> 1         M Percent
#> 2         D Percent
#> 3         D Percent
#> 4         D Percent
#> 5         D Percent
#> 6         D Percent
#> 7         D Percent
#> 8         W Percent
```

[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md)
searches all of FRED:

``` r

found <- fred_search("consumer price index", limit = 5, order_by = "popularity")
found[, c("id", "title", "popularity")]
#> # FRED: search · query='consumer price index' · 5 rows
#>               id
#> 1       CPIAUCSL
#> 2 FPCPITOTLZGUSA
#> 3       CPILFESL
#> 4       CPIAUCNS
#> 5          PCEPI
#>                                                                                               title
#> 1                      Consumer Price Index for All Urban Consumers: All Items in U.S. City Average
#> 2                                                  Inflation, consumer prices for the United States
#> 3 Consumer Price Index for All Urban Consumers: All Items Less Food and Energy in U.S. City Average
#> 4                      Consumer Price Index for All Urban Consumers: All Items in U.S. City Average
#> 5                                         Personal Consumption Expenditures: Chain-type Price Index
#>   popularity
#> 1         94
#> 2         82
#> 3         81
#> 4         81
#> 5         81
```

[`fred_browse()`](https://charlescoverdale.github.io/fred/reference/fred_browse.md)
prints FRED’s categories, and `fred_browse(<number>)` those inside one
of them.

## Recessions and Fed meetings

Dates that charts and event studies need, offline. The NBER dates US
recessions by month, from the peak of activity to the trough:

``` r

tail(fred_recession_dates(), 4)
#> # FRED: recession_dates · 4 rows
#>          peak     trough duration_months
#> 31 1990-07-01 1991-03-01               8
#> 32 2001-03-01 2001-11-01               8
#> 33 2007-12-01 2009-06-01              18
#> 34 2020-02-01 2020-04-01               2
```

``` r

fred_fomc_dates(year = 2027)
#> # FRED: fomc_dates · 8 rows
#>         date    type   sep
#> 1 2027-01-27 regular FALSE
#> 2 2027-03-17 regular  TRUE
#> 3 2027-04-28 regular FALSE
#> 4 2027-06-09 regular  TRUE
#> 5 2027-07-28 regular FALSE
#> 6 2027-09-15 regular  TRUE
#> 7 2027-10-27 regular FALSE
#> 8 2027-11-17 regular  TRUE
```

`sep` marks the meetings with new economic projections.

## Citing the data

``` r

fred_cite_series("GDPC1", format = "text")
#> [1] "Federal Reserve Bank of St. Louis. (2026). Real Gross Domestic Product [GDPC1]. FRED, Federal Reserve Bank of St. Louis. https://fred.stlouisfed.org/series/GDPC1. Accessed 26 December 2026."
```

[`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md)
records what each dataset holds and a hash of it, to keep next to your
code. The same data always give the same hash, so a reader can check
that they have what you had.

## The cache

Downloads are kept for 24 hours, so running a script twice does not
fetch the data again. `fred_series(..., cache = FALSE)` fetches anyway,
`options(fred.cache_ttl = 1)` keeps files for one hour instead, and
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md)
deletes them.

## Next

- [`vignette("multi-series-workflows")`](https://charlescoverdale.github.io/fred/articles/multi-series-workflows.md):
  several series at once, joined and changed to the same frequency.
- [`vignette("inflation-revisions")`](https://charlescoverdale.github.io/fred/articles/inflation-revisions.md):
  how much inflation figures change after they are published.
- [`vignette("nowcasting-with-fred")`](https://charlescoverdale.github.io/fred/articles/nowcasting-with-fred.md):
  testing a forecast on the data there were at the time.
