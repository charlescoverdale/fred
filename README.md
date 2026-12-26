<!-- README.md is made from README.Rmd by vignettes/precompute.R. Edit README.Rmd. -->



# fred
[![CRAN status](https://www.r-pkg.org/badges/version/fred)](https://CRAN.R-project.org/package=fred) [![CRAN downloads](https://cranlogs.r-pkg.org/badges/fred)](https://CRAN.R-project.org/package=fred) [![Total Downloads](https://cranlogs.r-pkg.org/badges/grand-total/fred)](https://CRAN.R-project.org/package=fred) [![Lifecycle: stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable) [![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

**fred** brings US economic data from [FRED](https://fred.stlouisfed.org/), the St. Louis Fed's database of about 850,000 series from 128 sources, into R as tidy data frames. It also does three things most FRED wrappers don't: it returns any series as it stood on a past date, it downloads the FRED-MD and FRED-QD research databases, and it writes the citations and data manifests a paper needs.

```r
install.packages("fred")
```

<img src="https://charlescoverdale.github.io/fred/articles/figures/economy-curve-chart-1.png" alt="Heat map of the daily spread between the 10-year and 2-year US Treasury yields from 1976 to 2026, with NBER recessions outlined. Inversions, in red, come before every recession." width="100%" />

*Every inversion of the Treasury yield curve since 1976, made with fred. From [The US economy in five charts](https://charlescoverdale.github.io/fred/articles/economy.html).*

## Quick start

FRED needs a free API key. Request one at [fredaccount.stlouisfed.org/apikeys](https://fredaccount.stlouisfed.org/apikeys), add this line to your `~/.Renviron` file (open it with `file.edit("~/.Renviron")`), and restart R:

```
FRED_API_KEY=your_key_here
```

To try it without editing files, run `fred_set_key("your_key_here")` instead; it lasts for the session.

```r
library(fred)

# GDP, unemployment and CPI in one tidy data frame
macro <- fred_series(c("GDP", "UNRATE", "CPIAUCSL"))

# Year-on-year inflation, computed by FRED
cpi <- fred_series("CPIAUCSL", transform = "yoy_pct", from = "2020-01-01")

# Daily 10-year Treasury yield, averaged to monthly
yields <- fred_series("DGS10", frequency = "m")

# One column per series, plotted with NBER recessions shaded
labour <- fred_series(c("UNRATE", "CIVPART"), from = "2000-01-01",
                      format = "wide")
plot(labour)
```

Results are cached for 24 hours, so re-running a script or re-knitting a report does not download the data again.

## The data as it was: vintages

Economic data gets revised, sometimes by a lot. US GDP growth in the last quarter of 2008 was first published as -3.8% at an annual rate; today's figure is -8.5%. To backtest a forecast or judge a past decision, you need the data as it stood at the time. FRED's archive, ALFRED, keeps every vintage, and fred makes each one a single call.


``` r
# Real GDP growth in 2022 as first announced, at an annual rate
fred_first_release("GDPC1", from = "2022-01-01", to = "2022-12-31", units = "pca")
#> # FRED: 1 series · 4 obs · units=pca · first release
#>         date series_id    value realtime_start realtime_end
#> 1 2022-01-01     GDPC1 -1.41411     2022-04-28   2022-05-25
#> 2 2022-04-01     GDPC1 -0.93418     2022-07-28   2022-08-24
#> 3 2022-07-01     GDPC1  2.56665     2022-10-27   2022-11-29
#> 4 2022-10-01     GDPC1  2.89158     2023-01-26   2023-02-22

# How far each of those has been revised since, in percentage points
revised <- fred_vintage_revisions("GDPC1", from = "2022-01-01", to = "2022-12-31", units = "pca")
revised[, c("date", "first_value", "final_value", "revision_total")]
#> # FRED: 1 series · 4 obs · units=pca
#>         date first_value final_value revision_total
#> 1 2022-01-01    -1.41411    -1.01347        0.40064
#> 2 2022-04-01    -0.93418     0.55909        1.49327
#> 3 2022-07-01     2.56665     2.72286        0.15621
#> 4 2022-10-01     2.89158     2.70574       -0.18584
```

```r
# GDP as it looked on 1 March 2020
fred_as_of("GDP", date = "2020-03-01")

# Snapshots on chosen dates, stacked, with the date in `vintage_date`
fred_real_time_panel("GDP",
                     vintages = c("2020-04-30", "2020-07-31", "2021-01-31"))
```

Two guides use them on real questions: [how much US inflation gets revised](https://charlescoverdale.github.io/fred/articles/inflation-revisions.html), and [testing a GDP nowcast on the data of the day](https://charlescoverdale.github.io/fred/articles/nowcasting-with-fred.html).

## FRED-MD and FRED-QD (no API key needed)

[FRED-MD and FRED-QD](https://www.stlouisfed.org/research/economists/mccracken/fred-databases) are McCracken and Ng's monthly (about 125 series) and quarterly (about 245 series) panels of US macro data, the standard inputs for factor models and macro forecasting. They come from the St. Louis Fed website, not the API, so they work without a key.

```r
# Latest vintage, as published
md <- fred_md()

# Each series transformed to stationarity by its code, ready for a factor model
x <- fred_md(transform = TRUE)

# The database as it stood in April 2020, for a pseudo-real-time backtest
md_2020 <- fred_md(vintage = "2020-04")

# Quarterly database
qd <- fred_qd()
```

Vintages go back to August 1999 (FRED-MD) and May 2018 (FRED-QD). Past years come from zip archives of 20 to 50 MB, downloaded once and kept in the cache.

## Finding a series

Every FRED series has a short ID, such as `GDP`, `UNRATE` or `CPIAUCSL`.

```r
# About 50 popular series, offline
fred_catalogue(category = "Inflation")

# Search the whole database
fred_search("consumer price index")

# Browse the category tree
fred_browse()
```

## For papers and reports

```r
# BibTeX citation with the vintage you used and the agency that made the data
fred_cite_series("GDPC1", vintage_date = "2024-12-18", fetch_metadata = TRUE)

# YAML manifest with a hash of each dataset, to save alongside your code
gdp <- fred_series("GDPC1", from = "2020-01-01")
fred_manifest(gdp = gdp, file = "manifest.yml")

# NBER recession dates and FOMC meeting dates, offline
fred_recession_dates(from = "1948-01-01")
fred_fomc_dates(year = 2024, sep_only = TRUE)

# Unemployment in the 60 days either side of each 2024 projections meeting
ur <- fred_series("UNRATE", from = "2023-01-01")
meetings <- fred_fomc_dates(year = 2024, sep_only = TRUE)
fred_event_window(ur, events = meetings$date, window = c(-60L, 60L))
```

## Compared with fredr

[fredr](https://cran.r-project.org/package=fredr) has had no CRAN release since 29 January 2021. fred fetches several series in one call, caches results, reads FRED's long lists to the end instead of stopping at the first 1,000 rows, keeps within FRED's limit of 120 requests a minute, and adds the vintage, FRED-MD and citation tools above. It is built on `httr2`, and its only dependencies outside base R are `cli` and `httr2`.

## Learn more

- [Function reference](https://charlescoverdale.github.io/fred/reference/): every function, with examples
- [The US economy in five charts](https://charlescoverdale.github.io/fred/articles/economy.html): a worked showcase
- [Working with several series at once](https://charlescoverdale.github.io/fred/articles/multi-series-workflows.html): joining, changing frequency, plotting

## Related packages

| Package | Description |
|---|---|
| [`boe`](https://github.com/charlescoverdale/boe) | Bank of England data (peer central bank) |
| [`readecb`](https://github.com/charlescoverdale/readecb) | European Central Bank data (peer central bank) |
| [`readoecd`](https://github.com/charlescoverdale/readoecd) | OECD international data |
| [`yieldcurves`](https://github.com/charlescoverdale/yieldcurves) | Yield curve fitting (Nelson-Siegel, Svensson) |
| [`mpshock`](https://github.com/charlescoverdale/mpshock) | Monetary policy shock series (US/UK/AU) |
| [`inflationkit`](https://github.com/charlescoverdale/inflationkit) | Inflation analysis (decomposition, persistence, Phillips curve) |
| [`nowcast`](https://github.com/charlescoverdale/nowcast) | Economic nowcasting (bridge equations) |
| [`debtkit`](https://github.com/charlescoverdale/debtkit) | Debt sustainability analysis |
| [`readimf`](https://github.com/charlescoverdale/readimf) | IMF data (IFS, WEO, COFER, Direction of Trade) |

## Attribution

This product uses the FRED® API but is not endorsed or certified by the Federal Reserve Bank of St. Louis.

## Keywords

FRED, Federal Reserve, economic data, macroeconomic data, time series, US economy, interest rates, inflation, GDP, unemployment, monetary policy, St. Louis Fed, API, R package, ALFRED, real-time data, vintages, FRED-MD, FRED-QD
