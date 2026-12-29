# Dates of US recessions

The start and end of every US recession since 1857, as dated by the
National Bureau of Economic Research (NBER). With `flag`, says for each
of your own dates whether it was in a recession. Needs no key and no
internet.

## Usage

``` r
fred_recession_dates(from = NULL, to = NULL, flag = NULL)
```

## Arguments

- from, to:

  Optional dates: keep recessions with a peak on or after `from` and a
  trough on or before `to`. A `Date` or a `"YYYY-MM-DD"` string.

- flag:

  Optional vector of dates to look up. Cannot be used with `from` or
  `to`.

## Value

A data frame of class `fred_tbl`. Without `flag`, a row for each
recession: `peak` and `trough` (months, given by their first day) and
`duration_months`, counted from peak to trough as the NBER does. With
`flag`, a row for each of your dates: `date` and `in_recession` (`TRUE`
or `FALSE`). A missing date gives `NA`, and so does one before December
1854, where the NBER's dates begin, with a warning.

## Details

Source: [US Business Cycle Expansions and
Contractions](https://www.nber.org/research/data/us-business-cycle-expansions-and-contractions).
The table is part of the package, so a new recession needs a new version
of the package. The NBER announces a peak or a trough months after it
happens, so the latest dates may still change.

The peak is the last month of the expansion. A recession therefore runs
from the day after the peak month ends to the end of the trough month.
FRED's series `USREC` (monthly) and `USRECD` (daily) use the same rule,
and `flag` gives the same answers. A quarterly date is judged by its
first day.

## Examples

``` r
fred_recession_dates(from = "1948-01-01")
#> # FRED: recession_dates · 12 rows
#>          peak     trough duration_months
#> 1  1948-11-01 1949-10-01              11
#> 2  1953-07-01 1954-05-01              10
#> 3  1957-08-01 1958-04-01               8
#> 4  1960-04-01 1961-02-01              10
#> 5  1969-12-01 1970-11-01              11
#> 6  1973-11-01 1975-03-01              16
#> 7  1980-01-01 1980-07-01               6
#> 8  1981-07-01 1982-11-01              16
#> 9  1990-07-01 1991-03-01               8
#> 10 2001-03-01 2001-11-01               8
#> 11 2007-12-01 2009-06-01              18
#> 12 2020-02-01 2020-04-01               2

# Was the US in recession in each month of 2020?
fred_recession_dates(flag = seq(as.Date("2020-01-01"), by = "month",
                                length.out = 12))
#> # FRED: recession_dates · 12 rows
#>          date in_recession
#> 1  2020-01-01        FALSE
#> 2  2020-02-01        FALSE
#> 3  2020-03-01         TRUE
#> 4  2020-04-01         TRUE
#> 5  2020-05-01        FALSE
#> 6  2020-06-01        FALSE
#> 7  2020-07-01        FALSE
#> 8  2020-08-01        FALSE
#> 9  2020-09-01        FALSE
#> 10 2020-10-01        FALSE
#> 11 2020-11-01        FALSE
#> 12 2020-12-01        FALSE
```
