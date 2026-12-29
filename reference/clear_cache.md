# Delete the saved downloads

fred keeps what it downloads, so that running a script twice does not
fetch the data twice. `clear_cache()` deletes those files, and the next
call downloads again.

## Usage

``` r
clear_cache()
```

## Value

`NULL`, invisibly.

## Details

The files are in `tools::R_user_dir("fred", "cache")`. To keep them
somewhere else, use `options(fred.cache_dir = "path")`. In a folder set
that way, only files that fred saved are deleted, and anything else
there is left alone.

A saved series is used for 24 hours and then downloaded again;
`options(fred.cache_ttl = 1)` makes that one hour. If FRED cannot be
reached, an older copy is used, with a warning that gives its date.

## See also

Other settings:
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md),
[`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = file.path(tempdir(), "fred"))
clear_cache()
#> No saved files to delete.
options(op)
# }
```
