# Summarise revision behaviour for a FRED series

For each observation date, summarises how the value has been revised:
how many values have been published, the first and the current one, the
total revision (current minus first), the mean and standard deviation of
the changes, and how long the revising went on. Useful for choosing
series for real-time analysis (low-revision series are more reliable for
nowcasting).

## Usage

``` r
fred_vintage_revisions(
  series_id,
  from = NULL,
  to = NULL,
  cache = TRUE,
  units = "lin"
)
```

## Arguments

- series_id:

  Character. A single FRED series ID.

- from, to:

  Optional observation date range.

- cache:

  Logical. Cache the underlying vintage download for 24 hours (see the
  `cache` argument of
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)).
  Default `TRUE`.

- units:

  Character. Raw FRED units code. Default `"lin"` (levels). See Details
  for when to use another.

## Value

A `fred_tbl` with one row per observation date and columns

- `series_id`, `date`:

  the observation

- `n_vintages`:

  how many different values were published, one after another; a release
  that left the value as it was does not count

- `first_value`, `final_value`:

  the first value published and the current one

- `revision_total`:

  current minus first

- `revision_total_pct`:

  the same as a percentage of the size of the first value; `NA` if that
  is zero. It means little for a series that is itself a rate

- `revision_mean`, `revision_sd`:

  mean and standard deviation of the changes from one value to the next;
  `NA` with too few changes

- `days_to_final`:

  days from the first publication to the current value's

## Details

**Use growth rates for GDP, price indexes and anything else with a base
year.** The levels of such a series are all rewritten when the base year
moves. Real GDP for the first quarter of 2022 rose by about 9 per cent
in September 2023 because it moved from 2012 to 2017 dollars, not
because the economy was larger than thought. With `units = "pca"`
(growth at an annual rate), `"pch"` or `"pc1"`, a change of base year
has almost no effect.

As in
[`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
values published before FRED's archive of the series starts are not
known. Their "first" value is the one that stood on the archive's first
day, and a warning says how many there are.

## See also

Other reproducibility:
[`fred_cite_series()`](https://charlescoverdale.github.io/fred/reference/fred_cite_series.md),
[`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Revisions to real GDP growth, in percentage points at an annual rate
  rev <- fred_vintage_revisions("GDPC1", from = "2018-01-01", units = "pca")
  summary(abs(rev$revision_total))
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
