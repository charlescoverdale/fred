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

gdp <- fred_series("GDPC1", from = "2015-01-01")
gdp
```

The result is a `fred_tbl` — a data frame with provenance metadata
printed in the header (series ID, units, frequency, observation count).

## GDP and recession shading

The default [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
method automatically shades NBER recession periods. Here’s US real GDP
since 2015, showing the COVID-19 contraction:

``` r

library(ggplot2)

gdp <- load_example("gdp_example.csv")

recessions <- fred_recession_dates()
recessions <- recessions[recessions$trough >= min(gdp$date), ]

ggplot(gdp, aes(x = date, y = value)) +
  geom_rect(data = recessions,
            aes(xmin = peak, xmax = trough, ymin = -Inf, ymax = Inf),
            inherit.aes = FALSE, fill = "grey80", alpha = 0.5) +
  geom_line(colour = "#1A3A5C", linewidth = 0.7) +
  scale_x_date(date_breaks = "2 years", date_labels = "%Y") +
  scale_y_continuous(labels = scales::comma) +
  labs(title = "US Real GDP",
       subtitle = "Billions of chained 2017 dollars — shaded areas are NBER recessions",
       x = NULL, y = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        panel.grid.minor = element_blank())
```

![](fred_files/figure-html/gdp-plot-1.png)

## Labour market

``` r

labour <- fred_series(c("UNRATE", "CIVPART"), from = "2019-01-01")
```

``` r

labour <- load_example("labour_example.csv")

series_labels <- c("UNRATE" = "Unemployment rate",
                   "CIVPART" = "Participation rate")
labour$series <- series_labels[labour$series_id]

ggplot(labour, aes(x = date, y = value, colour = series)) +
  geom_line(linewidth = 0.8) +
  scale_colour_manual(values = c("Unemployment rate" = "#C0392B",
                                 "Participation rate" = "#1A3A5C")) +
  scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
  labs(title = "US labour market",
       subtitle = "Unemployment rate and labour force participation",
       x = NULL, y = "Per cent", colour = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
```

![](fred_files/figure-html/labour-plot-1.png)

## Inflation: headline vs core

``` r

inflation <- fred_series(
  c("CPIAUCSL", "CPILFESL"),
  from = "2019-01-01",
  transform = "yoy_pct"
)
```

``` r

inflation <- load_example("inflation_example.csv")

series_labels <- c("CPIAUCSL" = "Headline CPI",
                   "CPILFESL" = "Core CPI")
inflation$series <- series_labels[inflation$series_id]

ggplot(inflation, aes(x = date, y = value, colour = series)) +
  geom_line(linewidth = 0.8) +
  geom_hline(yintercept = 2.0, linetype = "dashed",
             colour = "grey50", linewidth = 0.3) +
  annotate("text", x = max(inflation$date), y = 2.0,
           label = "2% target", hjust = 1, vjust = -0.5,
           colour = "grey40", size = 3) +
  scale_colour_manual(values = c("Headline CPI" = "#C0392B",
                                 "Core CPI" = "#D4833B")) +
  scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
  labs(title = "US CPI inflation (year-on-year)",
       subtitle = "Headline vs core (excluding food and energy)",
       x = NULL, y = "Per cent", colour = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
```

![](fred_files/figure-html/inflation-plot-1.png)

## Interest rates

``` r

rates <- fred_series(
  c("DFF", "DGS2", "DGS10"),
  from = "2019-01-01"
)
```

``` r

rates <- load_example("rates_example.csv")

series_labels <- c("DFF" = "Fed Funds",
                   "DGS2" = "2-year Treasury",
                   "DGS10" = "10-year Treasury")
rates$series <- series_labels[rates$series_id]
rates$series <- factor(rates$series,
                       levels = c("Fed Funds", "2-year Treasury",
                                  "10-year Treasury"))

ggplot(rates, aes(x = date, y = value, colour = series)) +
  geom_line(linewidth = 0.7) +
  scale_colour_manual(values = c("Fed Funds" = "#1A3A5C",
                                 "2-year Treasury" = "#5A8A6E",
                                 "10-year Treasury" = "#C0392B")) +
  scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
  labs(title = "US interest rates",
       subtitle = "Federal Funds rate and Treasury yields",
       x = NULL, y = "Per cent", colour = NULL) +
  theme_minimal(base_size = 13) +
  theme(plot.title = element_text(face = "bold"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())
```

![](fred_files/figure-html/rates-plot-1.png)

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

For the full FRED database (800,000+ series), use
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md)
(requires API key).

## Transformations

Server-side transforms avoid manual computation and match exactly what
FRED itself shows:

``` r

gdp_growth <- fred_series("GDPC1", from = "2000-01-01",
                          transform = "yoy_pct")
plot(gdp_growth, ylab = "% YoY")
```

Available transforms: `"yoy_pct"`, `"mom_pct"`, `"log"`, `"log_diff"`,
and more. See
[`?fred_series`](https://charlescoverdale.github.io/fred/reference/fred_series.md).

## Recession and FOMC dates

Built-in reference data for event studies and annotation:

``` r

tail(fred_recession_dates())
#> # FRED: recession_dates · 6 rows
#>          peak     trough duration_months
#> 29 1980-01-01 1980-07-01               7
#> 30 1981-07-01 1982-11-01              17
#> 31 1990-07-01 1991-03-01               9
#> 32 2001-03-01 2001-11-01               9
#> 33 2007-12-01 2009-06-01              19
#> 34 2020-02-01 2020-04-01               3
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
#> [1] "Federal Reserve Bank of St. Louis. (2026). GDPC1 [GDPC1]. FRED, Federal Reserve Bank of St. Louis. https://fred.stlouisfed.org/series/GDPC1. Accessed 13 December 2026."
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
