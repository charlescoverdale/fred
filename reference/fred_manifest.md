# Snapshot a session's FRED downloads as a YAML manifest

Produces a YAML manifest describing one or more `fred_tbl` objects, with
query metadata, dimensions, date ranges, and an MD5 hash of each object.
Intended to be saved alongside paper code for reproducibility checks: if
the manifest still hashes to the same values, the data underlying the
analysis has not changed.

## Usage

``` r
fred_manifest(..., file = NULL)
```

## Arguments

- ...:

  `fred_tbl` objects (positional or named) or a single list of
  `fred_tbl` objects.

- file:

  Optional path to write the YAML manifest. If `NULL` (default), the
  manifest is returned as a `fred_manifest` object (printable).

## Value

A `fred_manifest` object (a character string with an attached print
method). If `file` is supplied, written to disk and returned invisibly.

## Details

The hash covers the column names and every value, with numbers to 15
significant digits. It does not cover the query, the version of R or the
computer, so the same data gives the same hash anywhere. Hashes from
fred 0.3.2 and earlier did depend on the version of R, and cannot be
compared with these.

A manifest shows that data have changed, but not what they were. FRED
revises its series, so to be able to fetch the same data again, use
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
with a fixed date.

Pass `fred_tbl` objects positionally, named, or as a list. If passed a
bare list, names from the list are used; otherwise objects are labelled
`obj_1`, `obj_2`, ...

## See also

Other reproducibility:
[`fred_cite_series()`](https://charlescoverdale.github.io/fred/reference/fred_cite_series.md),
[`fred_vintage_revisions()`](https://charlescoverdale.github.io/fred/reference/fred_vintage_revisions.md)

## Examples

``` r
x <- data.frame(date = as.Date("2024-01-01") + 0:2, value = c(1.5, 2, NA))
fred_manifest(x = x)
#> # FRED manifest
#> created: 2026-12-26T14:31:01+0000
#> r_version: 4.6.2
#> fred_version: 0.3.2.9000
#> n_objects: 1
#> objects:
#>   - name: x
#>     rows: 3
#>     cols: 2
#>     md5: a1bfa8b25123f5e81b34ae9846bc3fe2
#>     date_range: [2024-01-01, 2024-01-03]
#> 

# \donttest{
op <- options(fred.cache_dir = tempdir())
try({
  # Needs an API key
  gdp <- fred_series("GDPC1", from = "2020-01-01")
  un  <- fred_series("UNRATE", from = "2020-01-01")
  fred_manifest(gdp = gdp, unrate = un)
  fred_manifest(gdp = gdp, file = file.path(tempdir(), "manifest.yml"))
})
#> Error in fred_get_key() : No FRED API key found.
#> ℹ Set one with `fred_set_key()` or the `FRED_API_KEY` environment variable.
#> ℹ Register for a free key at <https://fredaccount.stlouisfed.org/apikeys>.
options(op)
# }
```
