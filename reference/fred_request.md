# Ask FRED for anything else

FRED's main service has about 30 endpoints: addresses that each answer
one kind of question. The other functions in this package cover the ones
most people need. `fred_request()` reaches all of them, among them
FRED's tags, categories, releases and sources. It returns FRED's reply
as a list. FRED's maps and version 2 of its service have other
addresses, and are not covered.

## Usage

``` r
fred_request(endpoint, ...)
```

## Arguments

- endpoint:

  The endpoint, such as `"series/observations"`: what follows
  `https://api.stlouisfed.org/fred/` in FRED's documentation.

- ...:

  Parameters by name, each a single value, such as `series_id = "GDP"`.
  Several tags go in one string, separated by semicolons:
  `tag_names = "usa;quarterly"`. Dates can be `Date` values. `NULL`
  leaves a parameter out. The key is added for you.

## Value

FRED's reply, as a list. Nothing is saved in the cache.

## Which endpoint

These are the common ones. The [full
list](https://fred.stlouisfed.org/docs/api/fred/) gives every parameter.

|  |  |  |  |
|----|----|----|----|
| To get | `endpoint` | Parameters | Look in |
| Every release | `"releases"` |  | `$releases` |
| The release a series belongs to | `"series/release"` | `series_id` | `$releases` |
| The series in a release | `"release/series"` | `release_id` | `$seriess` |
| Every source | `"sources"` |  | `$sources` |
| The releases of a source | `"source/releases"` | `source_id` | `$releases` |
| A category | `"category"` | `category_id` | `$categories` |
| The categories inside it (0 is the top) | `"category/children"` | `category_id` | `$categories` |
| The series in a category | `"category/series"` | `category_id` | `$seriess` |
| Tags | `"tags"` | `search_text` | `$tags` |
| Tags found together with others | `"related_tags"` | `tag_names` | `$tags` |
| The series with some tags | `"tags/series"` | `tag_names` | `$seriess` |
| Series updated lately | `"series/updates"` |  | `$seriess` |
| Every value a series has had | `"series/observations"` | `series_id`, `realtime_start = "1776-07-04"`, `realtime_end = "9999-12-31"` | `$observations` |

`$seriess`, with two s's, is FRED's own spelling.

## Turning the reply into a data frame

Each entry is a list, and FRED leaves out fields that are empty. So pick
the fields you want by name:

    releases <- fred_request("releases")$releases
    data.frame(id = sapply(releases, `[[`, "id"),
               name = sapply(releases, `[[`, "name"))

## Long lists

FRED sends at most 1,000 entries at a time (100,000 for observations),
and `$count` says how many there are. Ask for the next ones with
`offset`, in an order that has no ties:

    first <- fred_request("release/series", release_id = 53, order_by = "series_id")
    second <- fred_request("release/series", release_id = 53, order_by = "series_id",
                           offset = 1000)

Tags come in order of how many series they have, and many are level. Use
`order_by = "name"` to read more than 1,000 of them.

## When FRED says no

A failed request is an error of class `fred_error`, with one more class
that says why, for use with
[`tryCatch()`](https://rdrr.io/r/base/conditions.html):

- `fred_error_not_found`: no such series, release, category, tag or
  endpoint

- `fred_error_key`: no key, or one that FRED does not accept

- `fred_error_request`: anything else FRED will not do, in its own words

- `fred_error_rate_limit`: too many requests

- `fred_error_upstream`: FRED itself failed

- `fred_error_network`: no answer at all

A request that fails for a passing reason is tried up to four times.

## See also

Other settings:
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md),
[`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)

## Examples

``` r
# \donttest{
try({
  # The release that GDP belongs to
  fred_request("series/release", series_id = "GDP")$releases[[1]]$name

  # Tags about inflation, as a data frame
  tags <- fred_request("tags", search_text = "inflation")$tags
  data.frame(name = sapply(tags, `[[`, "name"),
             series = sapply(tags, `[[`, "series_count"))

  # The top of the category tree
  top <- fred_request("category/children", category_id = 0)$categories
  data.frame(id = sapply(top, `[[`, "id"), name = sapply(top, `[[`, "name"))
})
#> Error : FRED needs an API key, and none is set.
#> ℹ Get a free one at <https://fredaccount.stlouisfed.org/apikeys>.
#> ℹ Then use `fred_set_key("your_key")`, or put it in ~/.Renviron as
#>   `FRED_API_KEY`.
# }
```
