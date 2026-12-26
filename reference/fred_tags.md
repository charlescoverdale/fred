# List or search FRED tags

Returns FRED tags, optionally filtered by a search query. Tags are
keywords used to categorise series (e.g. "gdp", "monthly", "usa",
"seasonally adjusted").

## Usage

``` r
fred_tags(query = NULL, limit = Inf)
```

## Arguments

- query:

  Character. Optional search string to filter tags.

- limit:

  Maximum number of results, those with the most series first. Default
  `Inf`: every tag FRED sends, or every match for `query`.

## Value

A data frame of tags with columns including `name`, `group_id`, `notes`,
`popularity`, and `series_count`, with the largest `series_count` first.

## Details

FRED's replies are not quite the same from one call to the next: counts
of series move by a fraction of a percent, and a long list can lack a
few tags (about 1%) that another call has. Lists of series do not have
this problem.

## See also

Other tags:
[`fred_related_tags()`](https://charlescoverdale.github.io/fred/reference/fred_related_tags.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  fred_tags("inflation")

  # The 20 tags with the most series
  fred_tags(limit = 20)
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
