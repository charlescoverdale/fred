# Find tags related to a given tag

Returns the tags found on the series that carry the tag, or all of the
tags, that you name.

## Usage

``` r
fred_related_tags(tag_names, limit = Inf)
```

## Arguments

- tag_names:

  Character. One or more tag names, as a vector or separated by
  semicolons (e.g. `"gdp"`, `c("usa", "quarterly")`, `"usa;quarterly"`).

- limit:

  Maximum number of results, those with the most series first. Default
  `Inf`: every related tag.

## Value

A data frame of tags, as from
[`fred_tags()`](https://charlescoverdale.github.io/fred/reference/fred_tags.md).
`series_count` counts the series that carry both that tag and the ones
you named.

## See also

Other tags:
[`fred_tags()`](https://charlescoverdale.github.io/fred/reference/fred_tags.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  fred_related_tags("gdp")
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
