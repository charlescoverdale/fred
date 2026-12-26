# Generate a citation for a FRED series

Produces a citation string for a single FRED series in BibTeX, plain
text, or `bibentry` form. Works offline by default, with the series
title if the series is in
[`fred_catalogue()`](https://charlescoverdale.github.io/fred/reference/fred_catalogue.md)
and the series ID alone if not. An ID typed wrongly is then not noticed.

## Usage

``` r
fred_cite_series(
  series_id,
  vintage_date = NULL,
  format = c("bibtex", "text", "bibentry"),
  fetch_metadata = FALSE,
  accessed = Sys.Date()
)
```

## Arguments

- series_id:

  Character. A single FRED series ID.

- vintage_date:

  Optional character or Date. The vintage used. `NULL` (the default)
  cites the series as it stands on `accessed`.

- format:

  Character. One of `"bibtex"` (default), `"text"`, or `"bibentry"` (an
  R [`utils::bibentry`](https://rdrr.io/r/utils/bibentry.html) object).

- fetch_metadata:

  Logical. If `TRUE`, look up the title and the source. Requires an API
  key. If FRED cannot be reached, the offline citation is given, with a
  warning. Default `FALSE`.

- accessed:

  Character or Date. The day the data were downloaded. Default today.

## Value

A character string (`"bibtex"`, `"text"`) or a `bibentry` object.

## Details

Pass `fetch_metadata = TRUE` to look the series up (this needs an API
key). The citation then has FRED's title and names the organisation that
produces the data, as FRED asks: the U.S. Bureau of Economic Analysis
for GDP, for instance. A series that FRED does not have is an error.

Cite a specific vintage by passing `vintage_date`. This is essential for
reproducible research: a 2023 GDP figure published in October 2023 may
differ materially from the same observation as it appears today. The
citation then points to ALFRED, FRED's archive, and gives the vintage as
well as the day you looked it up. Use the date you gave to
[`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md).

## See also

Other reproducibility:
[`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md),
[`fred_vintage_revisions()`](https://charlescoverdale.github.io/fred/reference/fred_vintage_revisions.md)

## Examples

``` r
# BibTeX without an API call
fred_cite_series("GDPC1")
#> [1] "@misc{FRED_GDPC1_2026,\n  title        = {Real Gross Domestic Product [GDPC1]},\n  author       = {{Federal Reserve Bank of St. Louis}},\n  publisher    = {Federal Reserve Bank of St. Louis},\n  year         = {2026},\n  url          = {https://fred.stlouisfed.org/series/GDPC1},\n  urldate      = {2026-12-26},\n  note         = {FRED, Federal Reserve Bank of St. Louis}\n}"

# Plain-text citation pinned to a vintage date
fred_cite_series("UNRATE", vintage_date = "2024-06-01", format = "text")
#> [1] "Federal Reserve Bank of St. Louis. (2024). Unemployment Rate [UNRATE]. ALFRED, Federal Reserve Bank of St. Louis, vintage of 1 June 2024. https://alfred.stlouisfed.org/series?seid=UNRATE. Accessed 26 December 2026."

# \donttest{
try({
  # The official title and source (requires an API key)
  fred_cite_series("GDPC1", fetch_metadata = TRUE)
})
#> Warning: Could not look up "GDPC1", so the citation has no source.
#> ✖ No FRED API key found. ℹ Set one with `fred_set_key()` or the `FRED_API_KEY`
#>   environment variable. ℹ Register for a free key at
#>   <https://fredaccount.stlouisfed.org/apikeys>.
#> [1] "@misc{FRED_GDPC1_2026,\n  title        = {Real Gross Domestic Product [GDPC1]},\n  author       = {{Federal Reserve Bank of St. Louis}},\n  publisher    = {Federal Reserve Bank of St. Louis},\n  year         = {2026},\n  url          = {https://fred.stlouisfed.org/series/GDPC1},\n  urldate      = {2026-12-26},\n  note         = {FRED, Federal Reserve Bank of St. Louis}\n}"
# }
```
