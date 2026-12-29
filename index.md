# fred

Download US economic data into R from FRED, the database of the Federal
Reserve Bank of St. Louis, as it is today or as it stood on a past date.

## The past keeps changing

On 30 January 2009 the US government said how the economy had done in
the worst months of the financial crisis: it had shrunk at an annual
rate of 3.8%. Less than three weeks later a stimulus plan that was
expected to add [USD 787
billion](https://www.everycrsreport.com/reports/R40537.html) to the
deficit became law. Today the figure for the same three months is 8.5%.

Nobody made a mistake. The first figure for a quarter is an estimate,
and it is revised for years as tax records, surveys and new methods come
in. But it means that a chart drawn from today’s data shows something
that nobody could see at the time. Test a forecast on it, or judge a
decision by it, and you are cheating a little.

[FRED](https://fred.stlouisfed.org/) solves this. It holds hundreds of
thousands of series, and an archive called
[ALFRED](https://alfred.stlouisfed.org/) keeps the old versions of many
of them. The data are free for personal and non-commercial use. Getting
at them takes some care:

- **Every series has a code.** Unemployment is `UNRATE`. The price index
  that the Fed’s inflation target is set in is `PCEPI`
- **Numbers arrive as text,** with a full stop where a value is missing
- **The archive has its own rules,** such as how many versions a request
  may cover
- **Two well-known research databases, FRED-MD and FRED-QD,** are not in
  the service at all. They are files on another website, with past years
  in large zip archives

`fred` handles this and gives you a data frame.

## How is this different from what already exists?

You can ask FRED yourself. For growth as it was known on 30 January
2009, that looks like this:

``` r

# Without fred
url <- paste0("https://api.stlouisfed.org/fred/series/observations?series_id=GDPC1",
              "&units=pca&realtime_start=2009-01-30&realtime_end=2009-01-30",
              "&file_type=json&api_key=", Sys.getenv("FRED_API_KEY"))
gdp <- jsonlite::fromJSON(url)$observations
gdp$date <- as.Date(gdp$date)
gdp$value[gdp$value == "."] <- NA
gdp$value <- as.numeric(gdp$value)
# ... then wait and try again if FRED is busy, and save the result ...

# With fred
gdp <- fred_as_of("GDPC1", "2009-01-30", units = "pca")
```

There are other packages, and one may suit you better:

- [fredr](https://CRAN.R-project.org/package=fredr) has a function for
  each kind of question that FRED’s main service answers, so it is the
  better choice for browsing categories, tags and sources. It takes one
  series at a time and does not save downloads. Its last release was in
  January 2021
- [eFRED](https://CRAN.R-project.org/package=eFRED) covers most of the
  service too, takes several series at once, and builds tables of one
  measure for every US state. It was updated in October 2026
- [alfred](https://CRAN.R-project.org/package=alfred) gives every
  version of a series between two dates
- [BVAR](https://CRAN.R-project.org/package=BVAR) comes with one edition
  of FRED-MD and FRED-QD, less some series it had no permission for, and
  can apply the databases’ own transformations
- [fbi](https://github.com/cykbennie/fbi) reads a FRED-MD or FRED-QD
  file, applies those codes, and can remove outliers and fill gaps

`fred` is for the everyday job. It takes several series at once, works
out growth rates, saves what it downloads, gives the first figure
published for each date, and finds any past edition of FRED-MD and
FRED-QD.

## Installation

``` r

install.packages("fred")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/fred")
```

This page describes the development version. The [change
log](https://charlescoverdale.github.io/fred/news/) lists what differs
from the version on CRAN.

FRED needs a key, which is free: [ask for one
here](https://fredaccount.stlouisfed.org/apikeys). Then open the file
`.Renviron` with `file.edit("~/.Renviron")`, add this line, and restart
R:

``` R
FRED_API_KEY=your_key_here
```

## Examples

How bad was 2008, and who knew? Each example adds a piece to the answer.

### 1. What did the crisis do to jobs?

``` r

library(fred)

jobs <- fred_series("UNRATE", from = "2000-01-01")
tail(jobs, 3)
#> # FRED: 1 series · 3 obs
#>           date series_id value
#> 321 2026-09-01    UNRATE   4.2
#> 322 2026-10-01    UNRATE   4.1
#> 323 2026-11-01    UNRATE   4.0

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(jobs, main = "US unemployment rate, with recessions shaded",
     ylab = "% of the labour force", ylim = c(0, 16), yaxs = "i")
```

![Line chart of the US unemployment rate since 2000, with recessions
shaded](reference/figures/README-jobs-1.png)

Unemployment doubled, from 5.0% in December 2007 to 10.0% in October
2009. The recession, shaded, was over by then.

For several series at once, use
`fred_series(c("UNRATE", "CPIAUCSL"), format = "wide")`, which gives a
column for each.

### 2. How fast did the economy shrink?

`units = "pca"` asks for the change on the quarter before, at an annual
rate, which is how the US reports growth:

``` r

now <- fred_series("GDPC1", from = "2008-01-01", to = "2009-12-31", units = "pca")
first <- fred_first_release("GDPC1", from = "2008-01-01", to = "2009-12-31", units = "pca")

data.frame(quarter = paste(format(now$date, "%Y"), quarters(now$date)),
           first_published = first$realtime_start,
           first = round(first$value, 1),
           now = round(now$value, 1))
#>   quarter first_published first  now
#> 1 2008 Q1      2008-04-30   0.6 -1.7
#> 2 2008 Q2      2008-07-31   1.9  2.4
#> 3 2008 Q3      2008-10-30  -0.3 -2.1
#> 4 2008 Q4      2009-01-30  -3.8 -8.5
#> 5 2009 Q1      2009-04-29  -6.1 -4.5
#> 6 2009 Q2      2009-07-31  -1.0 -0.7
#> 7 2009 Q3      2009-10-29   3.5  1.4
#> 8 2009 Q4      2010-01-29   5.7  4.4
```

The first figures, from
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
said that the economy was still growing in early 2008. Today’s say that
it was shrinking.

### 3. How long did it take to find out?

[`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md)
lists the days on which a series changed, and
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
gives it as it stood on any day. Together they show one quarter through
time:

``` r

days <- fred_vintages("GDPC1")$vintage_date
days <- days[days >= as.Date("2009-01-30") & days <= as.Date("2012-12-31")]

q4 <- do.call(rbind, lapply(days, function(day) {
  fred_as_of("GDPC1", day, from = "2008-10-01", to = "2008-12-31", units = "pca")
}))

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(q4$realtime_start, q4$value, type = "s", lwd = 2, col = "#1f4e79",
     main = "Growth in the last quarter of 2008, by the date you looked",
     xlab = "", ylab = "% at an annual rate", ylim = c(-10, 0), yaxs = "i")
```

![Step chart of the growth rate for the last quarter of 2008 as
published on each date since January
2009](reference/figures/README-revisions-1.png)

A month after the first estimate the figure was −6.2%. It took until
July 2011 for it to reach −8.9%.

### 4. What did a forecaster have to work with?

[FRED-MD](https://www.stlouisfed.org/research/economists/mccracken/fred-databases)
is a table of about 125 monthly series that researchers use to test
forecasts. A new edition comes out each month, and you can ask for any
of them. No key is needed.

``` r

md <- fred_md(vintage = "2009-01")
dim(md)
#> [1] 600 127
tail(md[c("date", "PAYEMS", "UNRATE", "INDPRO")], 3)
#> # FRED: FRED-MD · vintage 2009-01 · 3 series · 3 months
#>           date PAYEMS UNRATE   INDPRO
#> 598 2008-10-01 136597    6.6 107.1369
#> 599 2008-11-01 136013    6.8 105.7123
#> 600 2008-12-01 135489    7.2 103.5966
```

In January 2009 a forecaster saw unemployment of 7.2% for December 2008.
`fred_md(vintage = "2009-01", transform = TRUE)` also takes out the
trends, using the code that the database gives for each series.

### 5. How do I find a series?

``` r

found <- fred_search("consumer sentiment", order_by = "popularity", limit = 3)
found[c("id", "title", "frequency", "units")]
#> # FRED: search · query='consumer sentiment' · 3 rows
#>                id                                                             title frequency
#> 1         UMCSENT                        University of Michigan: Consumer Sentiment   Monthly
#> 2            MICH                     University of Michigan: Inflation Expectation   Monthly
#> 3 CSCICP02CNM460S Consumer Opinion Surveys: Composite Consumer Confidence for China   Monthly
#>                units
#> 1  Index 1966:Q1=100
#> 2            Percent
#> 3 Percentage balance
```

The `id` goes into
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md).
The code is also in the address of every page on the [FRED
website](https://fred.stlouisfed.org/).

There are two guides: [The US economy in five
charts](https://charlescoverdale.github.io/fred/articles/economy.html)
and [How much does US inflation get
revised?](https://charlescoverdale.github.io/fred/articles/inflation-revisions.html).

## Functions

### Series

| Function | Description |
|----|----|
| [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md) | One or more series, with growth rates or a lower frequency if you ask |
| [`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md) | Find series by words in their title, or by code |
| [`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md) | What a series measures: title, units, frequency, dates and notes |

### Past versions

| Function | Description |
|----|----|
| [`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md) | A series as it stood on one day |
| [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md) | The first figure published for each date, and the day it came out |
| [`fred_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_vintages.md) | The days on which a series changed |
| [`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md) | The days on which a publication, such as the jobs report, came out |

### Research databases

| Function | Description |
|----|----|
| [`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md) | FRED-MD: about 125 monthly series, in any edition since August 1999 |
| [`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md) | FRED-QD: about 245 quarterly series, in any edition since May 2018 |

### Recessions

| Function | Description |
|----|----|
| [`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md) | Start and end of each US recession since 1857, or whether a date was in one. Works offline |
| [`plot()`](https://rdrr.io/r/graphics/plot.default.html) | A line for each series, with recessions shaded |

### Everything else

| Function | Description |
|----|----|
| [`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md) | The rest of FRED’s main service: categories, tags, sources and releases. Its help page has a recipe for each |
| [`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md) | Use a key for this session only |
| [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md) | Delete the files that the package has saved |

### Good to know

- **Saved files.** Downloads are kept in
  `tools::R_user_dir("fred", "cache")` and used for a day.
  `cache = FALSE` downloads again. `options(fred.cache_ttl = 1)` changes
  the day to an hour, and `options(fred.cache_dir = "path")` saves
  elsewhere
- **When FRED is down,** you get the saved copy and a warning with its
  date
- **How far back.** The archive starts on a different day for each
  series: in December 1991 for GDP, and not at all for some.
  [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md)
  warns about observations that were published before that
- **Growth rates, not levels.** When the base year of a price index or
  of real GDP moves, every level jumps. That is not a revision. Compare
  versions with `units = "pch"`, `"pca"` or `"pc1"`
- **Recession dates.** The NBER gives the month of the peak and of the
  trough. Like FRED’s own `USREC`, the package counts a recession from
  the month after the peak
- **Limits.** FRED allows 120 requests a minute, and the package slows
  down to stay below that. A search returns 5,000 series at most

## Academic references

- Croushore, D. (2011). Frontiers of real-time data analysis. *Journal
  of Economic Literature*, 49(1), 72-100.
  [doi:10.1257/jel.49.1.72](https://doi.org/10.1257/jel.49.1.72). A
  survey of what revisions do to forecasts, to models and to the study
  of monetary policy. A good place to start.
- McCracken, M. W. and Ng, S. (2016). FRED-MD: A monthly database for
  macroeconomic research. *Journal of Business & Economic Statistics*,
  34(4), 574-589.
  [doi:10.1080/07350015.2015.1086655](https://doi.org/10.1080/07350015.2015.1086655).
  How the monthly database is built, and what it can be used for. Cite
  it if you use
  [`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md).
- McCracken, M. W. and Ng, S. (2020). FRED-QD: A quarterly database for
  macroeconomic research. NBER Working Paper 26872.
  [doi:10.3386/w26872](https://doi.org/10.3386/w26872). The same for the
  quarterly database, with a study of how the choice of codes affects
  forecasts. Cite it if you use
  [`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md).

## Related packages

| Package | What it adds |
|----|----|
| [nowcast](https://github.com/charlescoverdale/nowcast) | Estimates of the current quarter from monthly data |
| [inflationkit](https://github.com/charlescoverdale/inflationkit) | Tools to take inflation apart |
| [yieldcurves](https://github.com/charlescoverdale/yieldcurves) | Curves fitted to interest rates such as FRED’s Treasury yields |
| [mpshock](https://github.com/charlescoverdale/mpshock) | Published measures of surprise changes in interest rates |
| [readecb](https://github.com/charlescoverdale/readecb), [boe](https://github.com/charlescoverdale/boe) | Data from the European Central Bank and the Bank of England |
| [readoecd](https://github.com/charlescoverdale/readoecd) | Comparable figures for the OECD’s member countries |
| [fredr](https://CRAN.R-project.org/package=fredr), [eFRED](https://CRAN.R-project.org/package=eFRED) | A function for each part of FRED’s main service |
| [fbi](https://github.com/cykbennie/fbi) | Ways to fill the gaps in FRED-MD |

## Licence

The package is under the MIT licence. This product uses the FRED® API
but is not endorsed or certified by the Federal Reserve Bank of
St. Louis. FRED’s [terms for its
API](https://fred.stlouisfed.org/docs/api/terms_of_use.html) and its
[legal terms](https://fred.stlouisfed.org/legal/terms/) apply to the
data. They allow personal, non-commercial and educational use, limit
commercial use, and don’t allow FRED’s content to be used to train
machine learning or AI systems. Some series belong to others, such as
share price indexes, and need the owner’s permission for anything but
personal use. Their notes, in
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
contain the word “Copyright”.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/fred/issues).

## Keywords

FRED, ALFRED, Federal Reserve, St. Louis Fed, US economic data, GDP,
inflation, unemployment, interest rates, real-time data, vintages, data
revisions, FRED-MD, FRED-QD, recessions, time series
