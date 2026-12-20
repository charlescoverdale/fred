# Changelog

## fred (development version)

### FRED-MD and FRED-QD

[`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md)
and
[`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md)
download McCracken and Ng’s monthly and quarterly databases for
macroeconomic research from the St. Louis Fed website. No API key is
needed. Any vintage can be requested, back to August 1999 for FRED-MD
and May 2018 for FRED-QD, for pseudo-real-time forecasting; vintages
from past years come from zip archives that are downloaded once and
cached. `transform = TRUE` applies each series’ transformation code as
the authors’ MATLAB code does; on the November 2026 vintages the result
is identical to `BVAR::fred_transform()`. FRED-QD dates are moved to the
first day of the quarter, so they join with
[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
output.

The latest vintage is read from the list of files on the St. Louis Fed
page, not from the site’s `current.csv`, which on 2026-12-20 still held
the October 2025 vintage.

Wide results with more than 20 columns now print only their first 8
columns and 10 rows, and
[`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md)
records the dataset and source file of FRED-MD and FRED-QD results.

### Stalled requests no longer hang the session

[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md),
and every function built on it, set no HTTP timeout, so a FRED server
that accepted the connection and then stalled hung the R session
indefinitely (and would hang a CRAN check). Requests now give up if the
connection takes over 20 seconds to open or the transfer stalls for 60
seconds, and report the usual “Failed to connect to the FRED API” error.
Slow but progressing downloads are unaffected.

## fred 0.3.2

CRAN release: 2026-11-01

### `fred_cache_info()` sizes were 1,024 times too large

`size_human` started counting from kilobytes and then stepped up a unit
before reporting, so a 47 KB cache was reported as “47.1 MB”. Sizes now
use the right unit.

### API errors are no longer reported as connection failures

[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md),
which every data function goes through, let
[`httr2::req_perform()`](https://httr2.r-lib.org/reference/req_perform.html)
raise on any HTTP error and reported all of them as “Failed to connect
to the FRED API. Check your internet connection”. A mistyped series ID
or an unregistered API key, both HTTP 400, sent users to check their
network, and the status-specific handling for 400, 404 and 429 below it
was unreachable. HTTP errors now reach that handling, and a 400 quotes
FRED’s own explanation (“The series does not exist.”, “The value for
variable api_key is not registered.”).

### Cached series now expire after 24 hours

[`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
cached each request under a key built from its arguments and returned
that copy on every later call, with no expiry. A call such as
`fred_series("UNRATE")` therefore kept returning the observations from
the first time it ran, without new releases or revisions, until the
cache was cleared or `cache = FALSE` was passed. Cached copies are now
downloaded again once they are 24 hours old. Set
`options(fred.cache_ttl = )` to a number of hours to change this (`Inf`
restores the old behaviour).

## fred 0.3.1

CRAN release: 2026-09-09

Resubmission of 0.3.0, which CRAN’s incoming checks rejected on
2026-09-08. Two problems, both now fixed.

- The `donttest` additional check ran
  [`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md)
  on a machine with no `FRED_API_KEY` and it aborted rather than failing
  gracefully. 0.3.0 wrapped 14 example blocks in
  [`try()`](https://rdrr.io/r/base/try.html) but missed 14 more,
  including every vintage helper and
  [`fred_get_key()`](https://charlescoverdale.github.io/fred/reference/fred_get_key.md)
  itself. All of them are wrapped now. Verified by extracting every
  generated example with `tools::Rd2ex(commentDonttest = FALSE)` and
  running all 35 with the API key unset: none errors.

- `inst/CITATION` carried `doi = "10.5281/zenodo.fred"`, a placeholder
  that was never replaced with a real deposit. It resolves to 404 on
  both CrossRef and DataCite, which CRAN flagged as an invalid DOI.
  There is no Zenodo record for this package, so the field has been
  removed rather than corrected.

## fred 0.3.0

A research-grade upgrade in three logical blocks: (1) discoverability
and reference data, (2) workflow utilities and the default plot method,
and (3) reproducibility helpers. 35 exports + 4 S3 methods, 275 tests,
three new vignettes.

### Examples now fail gracefully when the FRED API is unreachable

Every `\donttest{}` example that reaches the FRED API is wrapped in
[`try()`](https://rdrr.io/r/base/try.html). 14 blocks were affected.
CRAN runs these in its additional-issues donttest check, on build
machines the upstream host routinely refuses or rate-limits, and an
example that could not reach it was an ERROR rather than a printed
condition. The `options(op)` cache restore stays outside the
[`try()`](https://rdrr.io/r/base/try.html) so it runs either way.

This is the CRAN Repository Policy requirement that a package using an
internet resource fail gracefully when the resource is unavailable. It
is the rule obr was archived under on 2026-08-22.

### Discoverability and reference data

- New
  [`fred_catalogue()`](https://charlescoverdale.github.io/fred/reference/fred_catalogue.md)
  returns an offline curated catalogue of around 50 widely used FRED
  series (GDP, employment, inflation, rates, housing, financial,
  money/credit, trade/FX, consumer, fiscal). Filter by category or
  free-text. No API call required.
- New
  [`fred_browse()`](https://charlescoverdale.github.io/fred/reference/fred_browse.md)
  pretty-prints the FRED category tree. With no arguments, shows the
  eight top-level categories from a static reference (no API call). Pass
  a `category_id` to drill into children.
- New
  [`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
  returns NBER business-cycle reference dates (peak, trough, duration)
  since 1857. Pass a vector of dates to `flag` to get back
  per-observation in-recession indicators for use as a regression
  covariate.
- New
  [`fred_fomc_dates()`](https://charlescoverdale.github.io/fred/reference/fred_fomc_dates.md)
  returns FOMC scheduled meeting decision dates 2017 to 2026, including
  SEP-meeting flags. Selected unscheduled meetings during stress periods
  are included.
- `fred_tbl` now threads through
  [`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
  [`fred_category()`](https://charlescoverdale.github.io/fred/reference/fred_category.md),
  [`fred_category_children()`](https://charlescoverdale.github.io/fred/reference/fred_category_children.md),
  [`fred_category_series()`](https://charlescoverdale.github.io/fred/reference/fred_category_series.md),
  [`fred_releases()`](https://charlescoverdale.github.io/fred/reference/fred_releases.md),
  [`fred_release_series()`](https://charlescoverdale.github.io/fred/reference/fred_release_series.md),
  [`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md),
  [`fred_sources()`](https://charlescoverdale.github.io/fred/reference/fred_sources.md),
  [`fred_source_releases()`](https://charlescoverdale.github.io/fred/reference/fred_source_releases.md),
  [`fred_tags()`](https://charlescoverdale.github.io/fred/reference/fred_tags.md),
  [`fred_related_tags()`](https://charlescoverdale.github.io/fred/reference/fred_related_tags.md),
  and
  [`fred_updates()`](https://charlescoverdale.github.io/fred/reference/fred_updates.md).
  Their print headers now show the endpoint and search query (where
  applicable).
- New
  [`summary.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/summary.fred_tbl.md)
  prints query metadata, dimensions, date range, and value range before
  the standard `summary.data.frame` output.
- New `[.fred_tbl()` preserves the `fred_tbl` class and `fred_query`
  attribute when subsetting.

### Workflow utilities and plotting

- New
  [`fred_event_window()`](https://charlescoverdale.github.io/fred/reference/fred_event_window.md)
  extracts data inside a `c(before, after)` day window around event
  dates. Works on both long and wide format. Handy for event studies
  around FOMC decisions, recession peaks, or release dates.
- New
  [`fred_aggregate()`](https://charlescoverdale.github.io/fred/reference/fred_aggregate.md)
  aggregates long or wide format data to a coarser calendar frequency
  (week / month / quarter / year) using `mean`, `sum`, `first`, `last`,
  `median`, `min`, or `max`. Complements server-side aggregation in
  `fred_series(frequency = ...)`.
- New
  [`fred_interpolate()`](https://charlescoverdale.github.io/fred/reference/fred_interpolate.md)
  fills `NA` values via last-observation-carry- forward (`"locf"`) or
  linear interpolation (`"linear"`). Useful for mixed-frequency
  analysis.
- New
  [`plot.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/plot.fred_tbl.md)
  default plot method. Detects long or wide format, draws one line per
  series, and shades NBER recession periods. Uses base graphics: no
  `ggplot2` dependency.

### Reproducibility helpers

- New
  [`fred_cite_series()`](https://charlescoverdale.github.io/fred/reference/fred_cite_series.md)
  produces a citation for a FRED series in BibTeX, plain text, or
  `bibentry` form. Works offline (falls back to the series ID as the
  title); pass `fetch_metadata = TRUE` to use the official series title
  from
  [`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md).
  Supports vintage-date pinning so cited data is reproducible even after
  revisions.
- New
  [`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md)
  snapshots one or more `fred_tbl` objects as a YAML manifest with query
  metadata, dimensions, date range, and an MD5 hash of each object.
  Saving the manifest alongside paper code lets reviewers verify that
  the underlying data is unchanged.
- New
  [`fred_vintage_revisions()`](https://charlescoverdale.github.io/fred/reference/fred_vintage_revisions.md)
  returns per-observation revision summary statistics (n_vintages,
  first/final value, total revision, mean/SD of inter-vintage changes,
  days to final). Useful for choosing low-revision series for nowcasting
  and real-time analysis.

### Vignettes

- New vignette `multi-series-workflows`: fetch, transform, widen, plot.
- New vignette `nowcasting-with-fred`: pseudo-real-time GDP nowcasting
  using monthly indicators, with vintage-aware backtesting (pairs with
  the `nowcast` package).
- New vignette `inflation-revisions`: tracking core inflation revisions
  using
  [`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)
  aligned to FOMC SEP meeting dates.

### Documentation

- CITATION updated to v0.3.0 (was outdated against 0.1.0).
- New `CITATION.cff` file at the repository root for the GitHub citation
  widget and Zenodo deposit workflow.

## fred 0.2.0

CRAN release: 2026-04-11

### New features

- [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
  gains a `format` argument. Pass `format = "wide"` to get one row per
  date with a column per series, instead of the default long layout.
- [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
  gains a `transform` argument with readable aliases for the FRED
  `units` codes: `"level"`, `"diff"`, `"yoy_diff"`, `"qoq_pct"`,
  `"yoy_pct"`, `"annualised"`, `"log"`, `"log_diff"`, and more. The raw
  `units` codes still work; `transform` and `units` are mutually
  exclusive.
- New real-time and vintage helpers built on the ALFRED endpoint:
  - [`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
    returns a series as it appeared on a chosen vintage date.
  - [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md)
    returns only the initial release of each observation, with no
    subsequent revisions.
  - [`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md)
    returns the full revision history.
  - [`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)
    returns the values that were available on each of a chosen set of
    vintage dates.
- New
  [`fred_cache_info()`](https://charlescoverdale.github.io/fred/reference/fred_cache_info.md)
  reports the cache directory, file count, total size, and per-file
  metadata. Useful for debugging stale results.
- All observation results are now returned as `fred_tbl`, a thin
  `data.frame` subclass with a one-line provenance header showing the
  query (series count, observation count, units, transform, frequency,
  vintage). The header is informational; downstream code can keep
  treating the result as a plain data frame.

### Internals

- The cache key format is unchanged for default arguments, so caches
  built under 0.1.x are still picked up after upgrade. Realtime,
  output-type, and vintage requests are cached under distinct keys.

## fred 0.1.2

CRAN release: 2026-03-19

- Removed non-existent pkgdown URL from DESCRIPTION.

## fred 0.1.1

- Examples now use `\donttest` with
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) cache instead of
  `\dontrun`, fixing CRAN policy compliance.
- Cache directory is now configurable via
  `options(fred.cache_dir = ...)`.

## fred 0.1.0

- Initial CRAN release.
- Core function
  [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
  for fetching one or more FRED time series.
- Server-side unit transformations and frequency aggregation.
- Local caching of downloaded data.
- Search, category, release, source, tag, and vintage endpoints.
