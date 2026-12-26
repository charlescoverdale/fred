# Get the current FRED API key

Returns the API key set via
[`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)
or the `FRED_API_KEY` environment variable, in that order. Raises an
error if no key is found. Typed on its own, it shows the key: take care
where the output goes.

## Usage

``` r
fred_get_key()
```

## Value

Character. The API key.

## See also

Other configuration:
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md),
[`fred_cache_info()`](https://charlescoverdale.github.io/fred/reference/fred_cache_info.md),
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md),
[`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)

## Examples

``` r
# Is there a key?
has_key <- !inherits(try(fred_get_key(), silent = TRUE), "try-error")
has_key
#> [1] FALSE
```
