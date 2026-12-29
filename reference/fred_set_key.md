# Set the FRED API key

FRED needs a free key. Get one at
<https://fredaccount.stlouisfed.org/apikeys>.

## Usage

``` r
fred_set_key(key)
```

## Arguments

- key:

  Your key: 32 letters and digits, as a character string.

## Value

`NULL`, invisibly.

## Details

`fred_set_key()` keeps the key for this R session only and writes
nothing to disk. To keep it for good, put this line in your `.Renviron`
file (`file.edit("~/.Renviron")` opens it) and restart R:

    FRED_API_KEY=your_key_here

A key given to `fred_set_key()` is used before the one in `.Renviron`.
[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md),
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md)
and
[`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
need no key.

## See also

Other settings:
[`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md),
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md)

## Examples

``` r
if (FALSE) { # \dontrun{
fred_set_key("your_key_here")
} # }
```
