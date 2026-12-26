# Inspect the local fred cache

Returns information about the local cache: where it lives, how many
files it contains, and how much disk space they take. Useful when
debugging stale results or deciding whether to call
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md).

## Usage

``` r
fred_cache_info()
```

## Value

A list with elements `dir`, `n_files`, `size_bytes`, `size_human`, and
`files` (a data frame with `name`, `size_bytes`, and `modified`
columns). Returns the same shape with zero counts if the cache directory
does not yet exist.

## See also

Other configuration:
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md),
[`fred_get_key()`](https://charlescoverdale.github.io/fred/reference/fred_get_key.md),
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md),
[`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)

## Examples

``` r
# \donttest{
op <- options(fred.cache_dir = file.path(tempdir(), "fred"))
fred_cache_info()
#> $dir
#> [1] "/tmp/RtmpACDJIy/fred"
#> 
#> $n_files
#> [1] 0
#> 
#> $size_bytes
#> [1] 0
#> 
#> $size_human
#> [1] "0 B"
#> 
#> $files
#> [1] name       size_bytes modified  
#> <0 rows> (or 0-length row.names)
#> 
options(op)
# }
```
