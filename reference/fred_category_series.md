# List series in a category

Returns the series that sit directly in a category. Series in its child
categories are not included; find those with
[`fred_category_children()`](https://charlescoverdale.github.io/fred/reference/fred_category_children.md).

## Usage

``` r
fred_category_series(category_id, limit = Inf)
```

## Arguments

- category_id:

  Integer. The category ID.

- limit:

  Maximum number of results to return, in order of series ID. Default
  `Inf`: every series, however many pages FRED needs.

## Value

A data frame of series metadata, one row per series, with the columns of
[`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md).

## See also

Other categories:
[`fred_category()`](https://charlescoverdale.github.io/fred/reference/fred_category.md),
[`fred_category_children()`](https://charlescoverdale.github.io/fred/reference/fred_category_children.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Series on real GDP and its components (category 106)
  fred_category_series(106, limit = 20)
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
