# Clear the fred cache

Deletes all locally cached FRED data files. The next call to any data
function will re-download from the FRED API.

## Usage

``` r
clear_cache()
```

## Value

Invisible `NULL`.

## Details

In a folder set with `options(fred.cache_dir = )`, only files that fred
downloaded are deleted. Anything else there is left alone.

## See also

Other configuration:
[`fred_cache_info()`](https://charlescoverdale.github.io/fred/reference/fred_cache_info.md),
[`fred_get_key()`](https://charlescoverdale.github.io/fred/reference/fred_get_key.md),
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md),
[`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = file.path(tempdir(), "fred"))
clear_cache()
#> No cache to clear.
options(op)
# }
```
