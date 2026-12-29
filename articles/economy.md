# The US economy in five charts

The Federal Reserve Bank of St. Louis’s FRED database holds more than
800,000 US and international time series. fred reaches them with one
function,
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md),
and adds the reference dates economists keep reaching for, such as
[`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
for the NBER business cycle.

This article tells five stories about the US economy since the 1960s,
with the data running to late 2026. Each starts from the fred calls that
fetch it. The chart styling is left out to keep the page readable; the
[full
source](https://github.com/charlescoverdale/fred/blob/main/vignettes/articles/economy.Rmd.orig)
has every line. The data were downloaded from FRED on 29 December 2026.
FRED series are revised with each release, so later downloads may differ
slightly.

``` r

library(fred)
```

## 1. The yield curve’s false alarm

When the 10-year Treasury yield falls below the 2-year, markets are
betting that the Fed will soon have to cut rates. That inversion has
come before every US recession for half a century, which makes it one of
the most watched charts in finance.

``` r

curve <- fred_series("T10Y2Y")              # daily, 10-year minus 2-year
curve <- curve[!is.na(curve$value), ]
recessions <- fred_recession_dates(from = "1976-01-01")

# Runs of consecutive trading days with the curve inverted
runs <- rle(curve$value < 0)
last <- cumsum(runs$lengths)
inversions <- data.frame(start = curve$date[last - runs$lengths + 1],
                         end = curve$date[last],
                         days = runs$lengths)[runs$values, ]
head(inversions[order(-inversions$days), ], 3)
#>         start        end days
#> 84 2022-07-06 2024-08-26  537
#> 2  1978-08-18 1980-05-01  423
#> 4  1980-09-12 1981-10-23  278
```

![Heat map of the daily spread between the 10-year and 2-year US
Treasury yields, one row per year from 1976 to 2026 and one column per
week, with NBER recessions outlined. Red marks an inverted curve. Red
runs appear before every recession, between 6 and 24 months ahead. The
longest, 537 trading days from July 2022 to August 2024, reached −1.08
percentage points and has not been followed by a
recession.](figures/economy-curve-chart-1.png)

The curve inverted ahead of each of the six recessions since 1976,
between 6 and 24 months before it began (the 1980 and 1981 recessions
count as one: the curve was inverted for most of the time from August
1978 to October 1981). The 2020 entry is generous: the curve was
inverted for only three trading days in August 2019, six months before a
recession caused by a pandemic rather than by the business cycle. Then
in July 2022 it inverted for 537 trading days in a row, the longest run
since the series began in 1976, and at −1.08 points the deepest since
1981. It ended in August 2024, the curve has been positive since early
September of that year, and no NBER recession has followed. Only one
earlier inversion, a few weeks in 1998, came to nothing.

## 2. Goods lit the fire, shelter kept it burning

The 2021-22 inflation surge took prices to their fastest rise in four
decades. Splitting it into its parts shows two waves with different
causes, and different speeds of retreat.

``` r

prices <- fred_series(
  c("CPIAUCSL",          # all items
    "CUSR0000SACL1E",    # goods excluding food and energy
    "CUSR0000SAH1"),     # shelter
  from = "2018-01-01", transform = "yoy_pct", format = "wide"
)
names(prices) <- c("date", "all", "goods", "shelter")
peaks <- sapply(prices[-1], function(x) as.character(prices$date[which.max(x)]))
rbind(peak = round(sapply(prices[-1], max, na.rm = TRUE), 1), peak_month = peaks)
#>            all          goods        shelter     
#> peak       "9"          "12.5"       "8.2"       
#> peak_month "2022-06-01" "2022-02-01" "2023-03-01"
```

![Year-on-year inflation in the US consumer price index from 2018 to
2026: all items, core goods and shelter. Core goods inflation peaked
first, at 12.5% in February 2022, and has since fallen to 0.7%. Shelter
peaked later, at 8.2% in March 2023, and has eased only to 3.7%.
All-items inflation peaked at 9.0% in June 2022 and stood at 3.7% in
November 2026.](figures/economy-inflation-chart-1.png)

Core goods inflation peaked at 12.5% in February 2022 and is now 0.7%.
Shelter took until March 2023 to peak, at 8.2%, and is still 3.7%.
Overall inflation, 9.0% at its peak in June 2022 (the highest since
1981), fell to 2.4% in January 2026 but has since climbed back to 3.7%.
These series are adjusted for the seasons. The figure in the headlines
is not, and it peaked at 9.1%. The gaps in the lines are October 2025
and October 2026: the BLS did not run its price survey in October 2025,
during the federal government shutdown, so neither month has a
year-on-year change.

## 3. From the lowest real rate on record to a 17-year high

What matters for borrowers is the policy rate after inflation. Subtract
core PCE inflation, the Fed’s preferred gauge, from the federal funds
rate and the 2021-24 cycle stands out.

``` r

ff  <- fred_series("FEDFUNDS")                           # monthly average
pce <- fred_series("PCEPILFE", transform = "yoy_pct")    # core PCE, y/y
real <- merge(ff, pce, by = "date", suffixes = c("_ff", "_pce"))
real$real_rate <- real$value_ff - real$value_pce
real <- real[!is.na(real$real_rate), c("date", "real_rate")]
real[c(which.min(real$real_rate), nrow(real)), ]
#>           date real_rate
#> 758 2022-02-01  -5.48866
#> 815 2026-11-01   0.46692
```

![Monthly US real policy rate, the federal funds rate minus core PCE
inflation, 1960 to 2026, shown as bars above and below zero. It fell to
−5.5% in February 2022, the lowest since the series began, then rose to
2.6% in June 2024, the highest since 2007. It was 0.5% in November
2026.](figures/economy-real-chart-1.png)

In February 2022, with the funds rate still near zero and core inflation
above 5%, the real rate hit −5.5%, the lowest since the series starts in
1960 and below even the −4.4% of March 1975. By June 2024 it was 2.6%,
the tightest since 2007. It has since eased to 0.5% (November 2026): the
Fed cut to 3.6% by January 2026 while core inflation stayed close to 3%,
and the funds rate was back up to 3.9% in November 2026.

## 4. The mortgage squeeze

Higher rates hit house buyers twice: in the monthly payment, and in
prices that had been bid up while money was cheap. Combine the median
price of new houses sold, the 30-year mortgage rate and median household
income, all on FRED, and you get the share of income it takes to pay for
the median new house. The price series covers new houses only, so this
tracks a buyer of a new build rather than the whole market. The income
data start in 1984, so the chart does too.

``` r

price  <- fred_series("MSPUS")             # median new house sold, quarterly
rate   <- fred_series("MORTGAGE30US", frequency = "q")   # weekly to quarterly
income <- fred_series("MEHOINUSA646N")                   # annual, USD

h <- merge(price[, c("date", "value")], rate[, c("date", "value")],
           by = "date", suffixes = c("_price", "_rate"))
h$year <- as.integer(format(h$date, "%Y"))
income$year <- as.integer(format(income$date, "%Y"))
h <- merge(h, data.frame(year = income$year, income = income$value))
h <- h[order(h$date), ]

# Principal and interest on a 30-year fixed loan with a 20% deposit
i <- h$value_rate / 1200
h$payment <- 0.8 * h$value_price * i / (1 - (1 + i)^-360)
h$share <- 100 * 12 * h$payment / h$income
range(h$date)
#> [1] "1984-01-01" "2025-10-01"
```

![Quarterly share of median household income needed for principal and
interest on a mortgage for the median-priced new US house, 1984 to 2025.
It was highest at 42% in Q3 1984, soon after the income data begin. It
fell to 19.4% in Q3 2020, then rose to 36.6% in Q4 2022, the highest
since 1990, and was 27.8% in Q4
2025.](figures/economy-housing-chart-1.png)

In Q3 2020 the payment on the median new house took 19.4% of the median
household’s income. By Q4 2022 it took 36.6%, the most since 1990: the
monthly payment had risen 107%, from USD 1,100 to USD 2,280, while
incomes rose far less. It has eased to 27.8% in Q4 2025, below the 31.3%
of the 2006 housing bubble but 8 points above the pandemic low.

## 5. A recession rule that cried wolf

Claudia Sahm’s rule says a recession has begun when the three-month
average unemployment rate rises half a point above its low of the
previous year. FRED publishes it as it would have been read at the time,
from unrevised data.

``` r

sahm <- fred_series("SAHMREALTIME")
sahm <- sahm[!is.na(sahm$value), ]
recessions_60 <- fred_recession_dates(from = "1959-01-01")

# The rule fires in a month when the indicator reaches 0.5 from below
fired <- sahm$date[sahm$value >= 0.5 & c(NA, head(sahm$value, -1)) < 0.5]
fired <- fired[!is.na(fired)]
# For each recession, the first time from six months before its start
lag <- sapply(seq_len(nrow(recessions_60)), function(k) {
  hit <- fired[fired >= recessions_60$peak[k] - 183 &
               fired <= recessions_60$trough[k]]
  if (!length(hit)) return(NA)
  round(as.numeric(min(hit) - recessions_60$peak[k]) / 30.44)
})
data.frame(recession = format(recessions_60$peak, "%Y"), months_after = lag)
#>   recession months_after
#> 1      1960            4
#> 2      1969           -2
#> 3      1973            4
#> 4      1980            3
#> 5      1981            4
#> 6      1990            4
#> 7      2001            3
#> 8      2007            4
#> 9      2020            2
```

![Real-time Sahm rule recession indicator, monthly, 1959 to 2026, with
NBER recessions shaded and a line at the 0.5 trigger. It crossed 0.5
within 4 months of the start of all 9 recessions. It also crossed in
1976 and 2024 with no recession, reaching 0.57 in 2024, and was −0.03 in
November 2026.](figures/economy-sahm-chart-1.png)

The rule had fired by four months into each of the nine recessions since
1960, often before the NBER had dated them. In October 1969 it fired two
months early, but only for a month, and then again in February 1970. It
has fired without a recession twice. The first was a single month,
November 1976, with no downturn to follow. Then in July 2024 it fired
for three months, peaking at 0.57, after unemployment drifted up from
3.4% in April 2023 to 4.3%, as first published. No recession followed,
and the indicator fell back below the trigger within months. A slow,
steady rise in unemployment can trip the rule without the sudden job
losses of a downturn: it is a rule of thumb, not a law. The indicator
stood at −0.03 in November 2026.

For more,
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md)
finds any of FRED’s series, and the [revisions
guide](https://charlescoverdale.github.io/fred/articles/inflation-revisions.md)
shows what forecasters saw at the time, the same idea as the real-time
Sahm indicator.
