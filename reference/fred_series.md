# Download one or more FRED series

The main function in the package. Give it series IDs and it returns a
data frame with a row for each date.

## Usage

``` r
fred_series(
  series_id,
  from = NULL,
  to = NULL,
  units = "lin",
  transform = NULL,
  frequency = NULL,
  aggregation = "avg",
  format = c("long", "wide"),
  cache = TRUE
)
```

## Arguments

- series_id:

  One or more FRED series IDs, such as `"GDP"` or
  `c("GDP", "UNRATE", "CPIAUCSL")`. Case does not matter; results use
  capitals, as FRED does.

- from, to:

  Optional first and last date: a `Date` or a `"YYYY-MM-DD"` string.
  FRED includes the period that `from` falls in, so the first row can
  have an earlier date: a quarterly series from `2026-06-15` starts on
  `2026-04-01`.

- units:

  FRED's code for a transformation. Default `"lin"`, for none.

- transform:

  A readable name for a transformation: see Details.

- frequency:

  A lower frequency to turn the series into: `"d"` (daily), `"w"`
  (weekly), `"bw"` (every two weeks), `"m"` (monthly), `"q"`
  (quarterly), `"sa"` (twice a year) or `"a"` (annual). `NULL`, the
  default, keeps the series' own. A higher frequency is an error. For a
  daily or weekly series, FRED fills in the newest period once most of
  its figures are in. A message says so if that period is not over, or
  if it is over but its last figures do not seem to be out yet. After a
  bank holiday that can be a false alarm. For a monthly or quarterly
  series the newest period is `NA` until all of it is in. Projections,
  which run past today, get no message. Missing values within a period
  are skipped.

- aggregation:

  How to combine the values when `frequency` is given: `"avg"` (average,
  the default), `"sum"` or `"eop"` (the last value of the period).

- format:

  `"long"` (the default) gives a row for each series and date. `"wide"`
  gives a row for each date and a column for each series, with `NA`
  where a series has no value. A quarterly series beside a monthly one
  has a value only in the first month of each quarter.

- cache:

  `TRUE` (the default) uses the copy on your computer if it is less than
  24 hours old. `FALSE` downloads the data again and replaces that copy.
  See
  [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md).

## Value

A data frame of class `fred_tbl`, which prints with a line on top that
says what it holds. Long: `date` (`Date`), `series_id` and `value`.
Wide: `date` and a numeric column for each series. A value that FRED
marks as missing is `NA`. FRED dates a period by its first day, so
`2026-07-01` is the third quarter of 2026 in a quarterly series.

## Details

FRED can transform a series before sending it, so there is no need to
work out growth rates yourself. Use a name in `transform` or FRED's own
code in `units`, not both:

|  |  |  |
|----|----|----|
| `transform` | `units` | Gives |
| `"level"`, `"raw"` | `"lin"` | The series as it is (the default) |
| `"diff"`, `"change"` | `"chg"` | Change from the period before |
| `"yoy_diff"` | `"ch1"` | Change from a year before |
| `"pop_pct"`, `"qoq_pct"`, `"mom_pct"` | `"pch"` | Percent change from the period before |
| `"yoy_pct"` | `"pc1"` | Percent change from a year before |
| `"annualised"`, `"qoq_annualised"` | `"pca"` | Percent change from the period before, compounded to an annual rate |
| `"log"` | `"log"` | Natural log |
| `"log_diff"` | `"cch"` | 100 times the change in the log |
| `"log_diff_annualised"` | `"cca"` | The same, at an annual rate |

The period is the series' own: on a daily series, `"mom_pct"` is the
change from the day before. FRED rounds transformed values to five
decimal places.

If FRED does not have one of the series, the call stops and says which.
A series with no observations between the dates asked for gives a
warning.

## See also

Other series:
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md),
[`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  gdp <- fred_series("GDP")

  # Several series, a column for each
  macro <- fred_series(c("GDP", "UNRATE"), format = "wide")

  # Percent change on a year earlier
  gdp_growth <- fred_series("GDP", transform = "yoy_pct")

  # The monthly average of a daily series
  rates <- fred_series("DGS10", frequency = "m")
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
options(op)
# }
```
