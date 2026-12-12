# Getting started with fred

The **fred** package provides clean, tidy access to over 800,000 time
series from the Federal Reserve Economic Data (FRED) API. It covers GDP,
employment, inflation, interest rates, exchange rates, housing, and much
more — all in a consistent interface with built-in caching, recession
shading, and reproducibility tools.

## Installation

``` r

install.packages("fred")
```

## API key

FRED requires a free API key. Get one in 30 seconds at
<https://fred.stlouisfed.org/docs/api/api_key.html>, then register it
once:

``` r

fred_set_key("your_key_here")
```

This stores the key in your user-level `.Renviron` so it persists across
sessions. Alternatively, set the `FRED_API_KEY` environment variable
directly.

## Fetching your first series

Every FRED series has a short ID. GDP is `"GDPC1"`, the unemployment
rate is `"UNRATE"`, headline CPI is `"CPIAUCSL"`:

``` r

library(fred)

gdp <- fred_series("GDPC1", from = "2000-01-01")
gdp
```

The result is a `fred_tbl` — a data frame with provenance metadata
printed in the header (series ID, units, frequency, observation count).

## Built-in recession shading

The default [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
method automatically shades NBER recession periods:

``` r

plot(gdp)
```

This is base R graphics with no extra dependencies. Recession shading
makes it immediately obvious how GDP behaves around downturns.

## Transformations

For growth rates and percent changes, use server-side transforms instead
of computing them manually. These match exactly what FRED itself shows:

``` r

gdp_growth <- fred_series("GDPC1", from = "2000-01-01",
                          transform = "yoy_pct")
plot(gdp_growth, ylab = "% YoY",
     main = "US real GDP growth (year-on-year)")
```

Available transforms include `"yoy_pct"` (year-on-year percent change),
`"mom_pct"` (month-on-month), `"log"`, `"log_diff"`, and more. See
[`?fred_series`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
for the full list.

## Multiple series

Pass a vector of IDs to fetch several series at once:

``` r

labour <- fred_series(
  c("UNRATE", "CIVPART", "EMRATIO"),
  from = "2000-01-01"
)
plot(labour, ylab = "%", main = "US labour market")
```

For cross-series analysis (correlations, regressions, scatter plots),
switch to wide format:

``` r

labour_wide <- fred_series(
  c("UNRATE", "CIVPART"),
  from = "2000-01-01",
  format = "wide"
)
head(labour_wide)
```

## Finding series

If you can’t remember a series ID, start with the offline catalogue of
~50 popular series:

``` r

fred_catalogue(category = "Interest Rates")
#> # FRED: catalogue · 8 rows
#>             id                                           title frequency
#> 1     FEDFUNDS                    Effective Federal Funds Rate         M
#> 2          DFF                    Federal Funds Effective Rate         D
#> 3         DGS2                 Market Yield on 2-Year Treasury         D
#> 4        DGS10                Market Yield on 10-Year Treasury         D
#> 5        DGS30                Market Yield on 30-Year Treasury         D
#> 6       T10Y2Y 10-Year Treasury Constant Maturity Minus 2-Year         D
#> 7 MORTGAGE30US             30-Year Fixed Rate Mortgage Average         W
#> 8       DGS3MO         3-Month Treasury Constant Maturity Rate         D
#>     units       category                                    description
#> 1 Percent Interest Rates       Monthly average effective fed funds rate
#> 2 Percent Interest Rates                 Daily effective fed funds rate
#> 3 Percent Interest Rates            Constant-maturity 2y Treasury yield
#> 4 Percent Interest Rates           Constant-maturity 10y Treasury yield
#> 5 Percent Interest Rates           Constant-maturity 30y Treasury yield
#> 6 Percent Interest Rates Yield-curve slope, classic recession indicator
#> 7 Percent Interest Rates             Freddie Mac PMMS 30y mortgage rate
#> 8 Percent Interest Rates       Constant-maturity 3-month Treasury yield
```

Search by keyword:

``` r

fred_catalogue(query = "housing")
#> # FRED: catalogue · 2 rows
#>       id                                        title frequency     units
#> 1  HOUST    Housing Starts: Total New Privately Owned         M Thousands
#> 2 PERMIT New Privately Owned Housing Units Authorized         M Thousands
#>   category             description
#> 1  Housing   Census housing starts
#> 2  Housing Census building permits
```

For the full FRED database (800,000+ series), use
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md):

``` r

fred_search("consumer sentiment")
```

Or browse the category tree:

``` r

fred_browse()
#> FRED top-level categories
#> -------------------------
#>    32991  Money, Banking, & Finance
#>       10  Population, Employment, & Labor Markets
#>    32992  National Accounts
#>        1  Production & Business Activity
#>    32455  Prices
#>    32263  International Data
#>     3008  U.S. Regional Data
#>    33060  Academic Data
#> 
#> Use fred_browse(id) to drill into a category.
```

## Inflation: headline vs core

A common first analysis — comparing headline and core CPI:

``` r

inflation <- fred_series(
  c("CPIAUCSL", "CPILFESL"),
  from = "2015-01-01",
  transform = "yoy_pct"
)
plot(inflation, ylab = "% YoY",
     main = "Headline vs core CPI inflation")
```

## Interest rates

The yield curve at a glance — short and long rates together:

``` r

rates <- fred_series(
  c("DFF", "DGS2", "DGS10", "DGS30"),
  from = "2000-01-01"
)
plot(rates, ylab = "Per cent",
     main = "US interest rates")
```

## Event windows

[`fred_event_window()`](https://charlescoverdale.github.io/fred/reference/fred_event_window.md)
isolates the behaviour of a series around specific dates — useful for
event studies:

``` r

fomc <- fred_fomc_dates(year = 2024)
ew <- fred_event_window(
  "DGS10",
  dates = fomc$date,
  window = c(-5, 5)
)
head(ew)
```

## Recession and FOMC dates

Built-in reference data for event studies and annotation:

``` r

head(fred_recession_dates())
#> # FRED: recession_dates · 6 rows
#>         peak     trough duration_months
#> 1 1857-06-01 1858-12-01              19
#> 2 1860-10-01 1861-06-01               9
#> 3 1865-04-01 1867-12-01              33
#> 4 1869-06-01 1870-12-01              19
#> 5 1873-10-01 1879-03-01              66
#> 6 1882-03-01 1885-05-01              39
```

``` r

fred_fomc_dates(year = 2025)
#> # FRED: fomc_dates · 8 rows
#>         date    type   sep
#> 1 2025-01-29 regular FALSE
#> 2 2025-03-19 regular  TRUE
#> 3 2025-05-07 regular FALSE
#> 4 2025-06-18 regular  TRUE
#> 5 2025-07-30 regular FALSE
#> 6 2025-09-17 regular  TRUE
#> 7 2025-10-29 regular FALSE
#> 8 2025-12-10 regular  TRUE
```

## Reproducibility

For paper-ready workflows,
[`fred_cite_series()`](https://charlescoverdale.github.io/fred/reference/fred_cite_series.md)
generates BibTeX or plain-text citations:

``` r

fred_cite_series("GDPC1", format = "text")
#> [1] "Federal Reserve Bank of St. Louis. (2026). GDPC1 [GDPC1]. FRED, Federal Reserve Bank of St. Louis. https://fred.stlouisfed.org/series/GDPC1. Accessed 12 December 2026."
```

And
[`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md)
creates a YAML manifest with per-object hashes to pin your data:

``` r

m <- fred_manifest(gdp)
m
```

## Caching

Data is cached locally for 24 hours by default. Use
[`fred_cache_info()`](https://charlescoverdale.github.io/fred/reference/fred_cache_info.md)
to see what’s stored,
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md)
to reset, or set `options(fred.cache_ttl = 1)` for a 1-hour TTL.

## Next steps

- [`vignette("multi-series-workflows")`](https://charlescoverdale.github.io/fred/articles/multi-series-workflows.md)
  — fetch, transform, widen, and plot multi-series macro panels
- [`vignette("inflation-revisions")`](https://charlescoverdale.github.io/fred/articles/inflation-revisions.md)
  — track how CPI estimates change across vintages using ALFRED
  real-time data
- [`vignette("nowcasting-with-fred")`](https://charlescoverdale.github.io/fred/articles/nowcasting-with-fred.md)
  — pseudo-real-time GDP nowcasting backtest with monthly indicators
