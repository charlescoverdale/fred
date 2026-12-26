# Set the FRED API key

Sets the API key used to authenticate requests to the FRED API. The key
lasts for the current R session only; it is not written to disk. To keep
it for later sessions, put `FRED_API_KEY=your_key_here` in your
`.Renviron` file instead (`file.edit("~/.Renviron")` opens it) and
restart R.

## Usage

``` r
fred_set_key(key)
```

## Arguments

- key:

  Character. A 32-character FRED API key.

## Value

Invisible `NULL`.

## Details

Register for a free API key at
<https://fredaccount.stlouisfed.org/apikeys>.

## See also

Other configuration:
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md),
[`fred_cache_info()`](https://charlescoverdale.github.io/fred/reference/fred_cache_info.md),
[`fred_get_key()`](https://charlescoverdale.github.io/fred/reference/fred_get_key.md),
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md)

## Examples

``` r
if (FALSE) { # \dontrun{
fred_set_key("your_api_key_here")
} # }
```
