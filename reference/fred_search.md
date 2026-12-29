# Search FRED for a series

Looks for words in the titles, units, frequencies, tags and notes of
FRED's series, and returns a table of the matches. The IDs in its `id`
column are what
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
wants.

## Usage

``` r
fred_search(
  query,
  type = "full_text",
  limit = 100L,
  order_by = "search_rank",
  filter_variable = NULL,
  filter_value = NULL,
  tag_names = NULL
)
```

## Arguments

- query:

  Words to look for, such as `"unemployment rate"`.

- type:

  `"full_text"` (the default) searches for words. `"series_id"` searches
  the IDs, and takes `*` for any characters: `"GDP*"`.

- limit:

  Most matches to return. Default 100. `Inf` for as many as FRED gives.

- order_by:

  `"search_rank"` (best match first, the default) or `"popularity"`
  (most popular first). Or `"series_id"`, `"title"`, `"units"`,
  `"frequency"`, `"seasonal_adjustment"`, `"last_updated"` or
  `"group_popularity"`, which start from the lowest: `"last_updated"`
  puts the longest untouched first.

- filter_variable, filter_value:

  Keep only series of one kind. `filter_variable` is `"frequency"`,
  `"units"` or `"seasonal_adjustment"`, and `filter_value` its value as
  FRED writes it, capitals included: `"Monthly"`, `"Percent"`,
  `"Seasonally Adjusted"`.

- tag_names:

  Keep only series that carry all of these tags, such as
  `c("usa", "quarterly")`. A tag that FRED does not have is an error.

## Value

A data frame of class `fred_tbl`, one row for each match, with the
columns of
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md)
and `group_popularity`. No rows if nothing matches.

## Details

FRED gives at most 5,000 matches for one search. A message says when
there are more matches than were returned. To narrow a search, use
`filter_variable` or `tag_names`.

## See also

Other series:
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md),
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md),
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)

## Examples

``` r
# \donttest{
try({
  found <- fred_search("consumer price index", order_by = "popularity")
  head(found[, c("id", "title", "frequency")])

  # Monthly series only
  fred_search("house prices", filter_variable = "frequency",
              filter_value = "Monthly", limit = 10)

  # IDs that start with GDPC
  fred_search("GDPC*", type = "series_id")
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
# }
```
