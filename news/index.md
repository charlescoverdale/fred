# Changelog

## fred (development version)

Every function was checked against what FRED, the NBER and the Federal
Reserve publish. Several gave wrong answers, and results change.

### Past vintages

- [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md),
  [`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md)
  and
  [`fred_vintage_revisions()`](https://charlescoverdale.github.io/fred/reference/fred_vintage_revisions.md)
  returned only missing values, because FRED names the columns of its
  reply after each vintage and the package looked for one called
  `value`. They now match FRED row for row. US real GDP growth in the
  four quarters of 2022 as first announced: -1.4%, -0.9%, 2.6% and 2.9%
  at an annual rate.
- [`fred_all_vintages()`](https://charlescoverdale.github.io/fred/reference/fred_all_vintages.md)
  has one row for each value an observation has had, with the days
  between which it stood.
- [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md)
  gives the first number published, not the “missing” that sometimes
  stands before it. It warns when FRED’s archive starts after the
  observation was published, so that the first release is not known.
- [`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md)
  returns one complete snapshot for each date, labelled in the new
  column `vintage_date`. It left out observations that had not changed
  since the previous vintage, and labelled the others with the release
  date, not the date asked for.
- Two panels with the same number of vintages and the same first and
  last date shared a cached file, so the second call returned the first
  call’s data.
- `frequency` is refused by the functions for which FRED cannot change
  it. Use
  [`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
  or
  [`fred_real_time_panel()`](https://charlescoverdale.github.io/fred/reference/fred_real_time_panel.md).
- [`fred_vintage_revisions()`](https://charlescoverdale.github.io/fred/reference/fred_vintage_revisions.md)
  gains `units`, for revisions to growth rates. In levels, a new base
  year counts as a revision.

### Recessions and Fed meetings

- [`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
  gave durations one month too long: the 2007 to 2009 recession lasted
  18 months, not 19. They now match the NBER for all 34 recessions.
- The `flag` argument, and the shading in
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html), stopped on
  the first day of the trough month. Days are now flagged from the month
  after the peak to the end of the trough month, as in FRED’s `USREC`
  and `USRECD`, which they match on every day since 1858.
- [`fred_fomc_dates()`](https://charlescoverdale.github.io/fred/reference/fred_fomc_dates.md)
  has the 2027 meetings, and warns for years outside its table.

### Aggregating and filling

- `fred_aggregate(by = "week")` lost the first days of the year or
  failed. Weeks start on Monday.
- A period with no values is `NA`. The sum was 0, and the minimum and
  maximum were infinite.
- `"first"` and `"last"` go by date, not by the order of the rows.
- `fred_interpolate(method = "linear")` goes by date. It went by row, so
  a gap of 31 days counted the same as one of 28.
- [`fred_interpolate()`](https://charlescoverdale.github.io/fred/reference/fred_interpolate.md)
  gains `by`, to turn a quarterly series into a monthly one, which its
  help said it did.
- Both stop if a series has more than one value for a date, and treat
  the vintages of a panel apart.

### Lists from FRED

- [`fred_tags()`](https://charlescoverdale.github.io/fred/reference/fred_tags.md)
  and
  [`fred_related_tags()`](https://charlescoverdale.github.io/fred/reference/fred_related_tags.md)
  repeated some tags and missed others when there were more than 1,000.
  FRED’s own replies vary a little, so a few tags can still be missing
  from a long list; the help says so.
- `limit` was ignored by the category, release and tag functions, which
  are now complete by default.
- [`fred_updates()`](https://charlescoverdale.github.io/fred/reference/fred_updates.md)
  returns at most 1,000 series. Beyond that FRED’s own pages repeat some
  and miss others.
- `popularity` and other counts are numbers, and `last_updated` is a
  time. They were text, so sorting by popularity put 9 above 80.
- A release, source, category or tag that does not exist is an error,
  not an empty result.

### Series, citations and the catalogue

- An error names the series at fault. Errors have classes, such as
  `fred_error_not_found`; see
  [`?fred_request`](https://charlescoverdale.github.io/fred/reference/fred_request.md).
- [`fred_cite_series()`](https://charlescoverdale.github.io/fred/reference/fred_cite_series.md)
  with `vintage_date` gave that date as the day the data were read. It
  now cites ALFRED and the vintage, and the day of access separately.
  `fetch_metadata = TRUE` names the agency that produced the data, and
  stops for a series that does not exist.
- `citation("fred")` gives the installed version. It said 0.3.1.
- [`fred_catalogue()`](https://charlescoverdale.github.io/fred/reference/fred_catalogue.md)
  has FRED’s own titles and units. It gave consumer credit (`TOTALSL`)
  in billions, not millions, and several index base years were out of
  date. It said that the Fed’s inflation target is for core PCE prices.
  The target is for headline PCE prices.
- [`fred_manifest()`](https://charlescoverdale.github.io/fred/reference/fred_manifest.md)
  gave a different hash for the same data in different versions of R.
  Hashes from earlier versions of fred do not match the new ones.
- [`fred_browse()`](https://charlescoverdale.github.io/fred/reference/fred_browse.md)
  reports a failed download. It printed an empty category.
- [`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md)
  finds the vintages of January to March 2019.
- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) puts dates at
  round years or months, keeps the legend off the lines, draws a line
  for each vintage of a panel, and draws a quarterly series that shares
  a table with a monthly one, which was invisible.

### Requests

- Requests stay within FRED’s limit of 120 a minute. A long session
  could send twice as many in its first minute and be refused. If FRED
  does refuse, the request waits and tries again, unless it asks for
  more than a minute, which is an error.
- Failures at FRED’s end (HTTP 500, 502 and 504) are tried again too.
- A download that fails or stops half way no longer leaves a damaged
  file in the cache.
- fred now needs httr2 1.2.2 or later.

### Guides

- All four guides are rebuilt from FRED data. The charts in “Getting
  started” were drawn from made-up numbers, and that guide wrongly said
  that
  [`fred_set_key()`](https://charlescoverdale.github.io/fred/reference/fred_set_key.md)
  saves the key. The guide on revisions said that core CPI inflation
  changes a lot after it is published. It hardly changes; core PCE
  inflation does. The guide on nowcasting said that errors in real time
  are 30% to 100% larger, with no source. It now runs the test.

### The cache

- [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md)
  deletes only files that fred downloaded. If you had pointed
  `options(fred.cache_dir = )` at a folder that held your own work, it
  deleted everything in it, including subfolders. The default cache
  folder was never affected.
  [`fred_cache_info()`](https://charlescoverdale.github.io/fred/reference/fred_cache_info.md)
  counts the same files. The package’s tests no longer clear your own
  cache.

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
