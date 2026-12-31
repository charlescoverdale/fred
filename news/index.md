# Changelog

## fred (development version)

### Headings of stacked tables

[`rbind()`](https://rdrr.io/r/base/cbind.html) of two tables kept only
the first one’s details. A table with GDP and unemployment was GDP alone
in [`summary()`](https://rdrr.io/r/base/summary.html) and in the title
of a chart, and the first line could give units, a transformation or a
vintage that the second table did not have. A stack now has the names of
all its series, and only the details that its tables share.

### Unfinished periods, and the Sahm rule in the guide

- [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md)
  and
  [`fred_as_of()`](https://charlescoverdale.github.io/fred/reference/fred_as_of.md)
  say so when you ask for a lower frequency and the newest period is not
  over. FRED fills it in once most of its figures are in, and does not
  mark it, so monthly jobless claims can seem to collapse. Projections
  that run past today, such as `GDPPOT`, get no message: their newest
  period is whole.
- They also say so when the period is over but its last figures are not
  out. On 2 December 2026 jobless claims for November came to 593,000
  without the last week, and to 776,000 the day after. The help said
  that FRED works out part of a period for every series. It does that
  for daily and weekly ones, and leaves the others empty until all of it
  is in.
- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) shades
  recessions on a log axis, `log = "y"`, and in the years that `xlim`
  adds before or after the data. It left them out without a message.
  With values of zero or less on a log axis it stopped. It now shows the
  rest.
- The guide to the US economy said that the Sahm rule fired six months
  before the 1981 recession. It was still on from the 1980 one. It
  switched off, and fired again four months after the start.
- The README says that FRED’s terms limit commercial use and forbid
  training AI on its content.

### Cut to thirteen functions

The package had 36 functions. It now does the everyday jobs: find a
series, get it as it is today or as it was on a past date, get FRED-MD
and FRED-QD, and mark recessions.
[`fred_request()`](https://charlescoverdale.github.io/fred/reference/fred_request.md)
reaches the rest of FRED’s main service. It gives a list, and its help
page shows how to turn that into a data frame.

| Removed | Use instead |
|----|----|
| `fred_releases()` | `fred_request("releases")$releases` |
| `fred_release_series()` | `fred_request("release/series", release_id = 53)$seriess` |
| `fred_sources()` | `fred_request("sources")$sources` |
| `fred_source_releases()` | `fred_request("source/releases", source_id = 18)$releases` |
| `fred_category()` | `fred_request("category", category_id = 106)$categories` |
| `fred_category_children()`, `fred_browse()` | `fred_request("category/children", category_id = 0)$categories` |
| `fred_category_series()` | `fred_request("category/series", category_id = 106)$seriess` |
| `fred_tags()` | `fred_request("tags", search_text = "inflation")$tags` |
| `fred_related_tags()` | `fred_request("related_tags", tag_names = "usa;quarterly")$tags` |
| `fred_updates()` | `fred_request("series/updates")$seriess` |
| `fred_catalogue()` | `fred_search("gdp", order_by = "popularity")` |
| `fred_all_vintages()` | `fred_request("series/observations", series_id = "GDPC1", realtime_start = "1776-07-04", realtime_end = "9999-12-31")$observations` |
| `fred_real_time_panel()` | `do.call(rbind, lapply(days, function(day) fred_as_of("GDPC1", day)))` |
| `fred_vintage_revisions()` | [`fred_series()`](https://charlescoverdale.github.io/fred/reference/fred_series.md) minus [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md), both with `units = "pca"` or another growth rate |
| `fred_aggregate()` | `fred_series("DGS10", frequency = "m")`, with `aggregation = "avg"`, `"sum"` or `"eop"` |
| `fred_interpolate()` | `approx(x$date, x$value, xout = x$date)`; add `method = "constant"` to carry the last value forward |
| `fred_event_window()` | `x[abs(as.numeric(x$date - event)) <= 5, ]` |
| `fred_fomc_dates()` | The [Fed’s calendar](https://www.federalreserve.gov/monetarypolicy/fomccalendars.htm) |
| `fred_cite_series()` | “Suggested citation” on the series’ page on the [FRED website](https://fred.stlouisfed.org/) |
| `fred_manifest()` | [`saveRDS()`](https://rdrr.io/r/base/readRDS.html) keeps the data and `attr(x, "fred_query")` says how they were asked for |
| `fred_cache_info()` | `list.files(tools::R_user_dir("fred", "cache"))` |
| `fred_get_key()` | `Sys.getenv("FRED_API_KEY")` |

FRED sends at most 1,000 entries at a time.
[`?fred_request`](https://charlescoverdale.github.io/fred/reference/fred_request.md)
shows how to ask for the next ones.

### If you used a removed function

These faults are in version 0.3.2:

- `fred_all_vintages()` and `fred_vintage_revisions()` returned only
  missing values.
- `fred_real_time_panel()` gave an observation once, not once for each
  date asked for, if it had not changed between them. It labelled the
  others with the day they were published, not the date asked for.
- `fred_aggregate()` gave 0 as the sum of a period with no values, and
  `by = "week"` could fail.
- `fred_interpolate(method = "linear")` went by row, not by date, so a
  gap of 31 days counted the same as one of 28.
- `fred_tags()` repeated some tags and missed others: asked for 3,000,
  it gave nearly 6,000 rows with about 5,000 different tags.
- `fred_catalogue()` had consumer credit (`TOTALSL`) in billions of
  dollars. It is in millions.
- `fred_cite_series()` with `vintage_date` gave that date as the day the
  data were read.

### Corrections: results change

- [`fred_first_release()`](https://charlescoverdale.github.io/fred/reference/fred_first_release.md)
  returned only missing values. It now gives the first number published
  for each date, and warns when the date is older than FRED’s archive,
  so that the first number is not known. US growth in the four quarters
  of 2022 as first announced: -1.4%, -0.9%, 2.6% and 2.9% at an annual
  rate.
- [`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
  gave durations one month too long: the 2007 to 2009 recession lasted
  18 months, not 19. They now match the NBER for all 34 recessions.
- `fred_recession_dates(flag = )`, and the shading in
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html), ended on the
  first day of the last month and began a month early. They now match
  FRED’s `USREC` and `USRECD`. A date before December 1854, where the
  NBER’s dates start, is `NA` with a warning. `flag` together with
  `from` or `to` is an error: it said that 1991 was not in a recession
  if `from` was 2000.
- [`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md)
  stopped at 1,000 series whatever `limit` said. It goes to 5,000, which
  is the most FRED allows, and says how many matches there are.
- In the results of
  [`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
  [`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md)
  and
  [`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md),
  dates are dates and counts are numbers. They were text, so popularity
  9 sorted above
  80. The columns are the same when nothing is found.
- A release that does not exist is an error. It was an empty table.
- Series IDs come back in capitals, as FRED writes them, however they
  were typed. `fred_series("gdp")` gives `GDP` in `series_id`, or as the
  column name with `format = "wide"`.
- [`clear_cache()`](https://charlescoverdale.github.io/fred/reference/clear_cache.md)
  deletes only files that the package saved. If
  `options(fred.cache_dir = )` pointed at a folder with your own work in
  it, it deleted that too. The usual folder was never affected.

### New

- [`fred_md()`](https://charlescoverdale.github.io/fred/reference/fred_md.md)
  and
  [`fred_qd()`](https://charlescoverdale.github.io/fred/reference/fred_qd.md)
  download FRED-MD and FRED-QD, McCracken and Ng’s research databases,
  in any edition since August 1999 and May 2018. `transform = TRUE`
  applies each series’ code as the authors’ own program does. No key is
  needed.
- When FRED cannot be reached, a saved copy is used even if it is more
  than a day old, with a warning that gives its date.
- Requests give up if FRED stops answering. They used to wait for ever.
  Passing faults are tried again, and the package stays within FRED’s
  limit of 120 requests a minute.
- Errors say which argument or series is at fault, and have classes such
  as `fred_error_not_found`. See
  [`?fred_request`](https://charlescoverdale.github.io/fred/reference/fred_request.md).
- [`plot()`](https://rdrr.io/r/graphics/plot.default.html) puts dates at
  round years or months, keeps the legend off the lines, and draws a
  quarterly series that shares a table with a monthly one, which did not
  show.
- The guides are down to two, both run on FRED’s data. The one on
  revisions said that core CPI inflation changes a lot after it is
  published. It hardly changes. Core PCE inflation does.
- The package now needs httr2 1.2.2 or later, and rlang.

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

- The `donttest` additional check ran `fred_all_vintages()` on a machine
  with no `FRED_API_KEY` and it aborted rather than failing gracefully.
  0.3.0 wrapped 14 example blocks in
  [`try()`](https://rdrr.io/r/base/try.html) but missed 14 more,
  including every vintage helper and `fred_get_key()` itself. All of
  them are wrapped now. Verified by extracting every generated example
  with `tools::Rd2ex(commentDonttest = FALSE)` and running all 35 with
  the API key unset: none errors.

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

- New `fred_catalogue()` returns an offline curated catalogue of around
  50 widely used FRED series (GDP, employment, inflation, rates,
  housing, financial, money/credit, trade/FX, consumer, fiscal). Filter
  by category or free-text. No API call required.
- New `fred_browse()` pretty-prints the FRED category tree. With no
  arguments, shows the eight top-level categories from a static
  reference (no API call). Pass a `category_id` to drill into children.
- New
  [`fred_recession_dates()`](https://charlescoverdale.github.io/fred/reference/fred_recession_dates.md)
  returns NBER business-cycle reference dates (peak, trough, duration)
  since 1857. Pass a vector of dates to `flag` to get back
  per-observation in-recession indicators for use as a regression
  covariate.
- New `fred_fomc_dates()` returns FOMC scheduled meeting decision dates
  2017 to 2026, including SEP-meeting flags. Selected unscheduled
  meetings during stress periods are included.
- `fred_tbl` now threads through
  [`fred_search()`](https://charlescoverdale.github.io/fred/reference/fred_search.md),
  `fred_category()`, `fred_category_children()`,
  `fred_category_series()`, `fred_releases()`, `fred_release_series()`,
  [`fred_release_dates()`](https://charlescoverdale.github.io/fred/reference/fred_release_dates.md),
  `fred_sources()`, `fred_source_releases()`, `fred_tags()`,
  `fred_related_tags()`, and `fred_updates()`. Their print headers now
  show the endpoint and search query (where applicable).
- New
  [`summary.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/summary.fred_tbl.md)
  prints query metadata, dimensions, date range, and value range before
  the standard `summary.data.frame` output.
- New `[.fred_tbl()` preserves the `fred_tbl` class and `fred_query`
  attribute when subsetting.

### Workflow utilities and plotting

- New `fred_event_window()` extracts data inside a `c(before, after)`
  day window around event dates. Works on both long and wide format.
  Handy for event studies around FOMC decisions, recession peaks, or
  release dates.
- New `fred_aggregate()` aggregates long or wide format data to a
  coarser calendar frequency (week / month / quarter / year) using
  `mean`, `sum`, `first`, `last`, `median`, `min`, or `max`. Complements
  server-side aggregation in `fred_series(frequency = ...)`.
- New `fred_interpolate()` fills `NA` values via last-observation-carry-
  forward (`"locf"`) or linear interpolation (`"linear"`). Useful for
  mixed-frequency analysis.
- New
  [`plot.fred_tbl()`](https://charlescoverdale.github.io/fred/reference/plot.fred_tbl.md)
  default plot method. Detects long or wide format, draws one line per
  series, and shades NBER recession periods. Uses base graphics: no
  `ggplot2` dependency.

### Reproducibility helpers

- New `fred_cite_series()` produces a citation for a FRED series in
  BibTeX, plain text, or `bibentry` form. Works offline (falls back to
  the series ID as the title); pass `fetch_metadata = TRUE` to use the
  official series title from
  [`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md).
  Supports vintage-date pinning so cited data is reproducible even after
  revisions.
- New `fred_manifest()` snapshots one or more `fred_tbl` objects as a
  YAML manifest with query metadata, dimensions, date range, and an MD5
  hash of each object. Saving the manifest alongside paper code lets
  reviewers verify that the underlying data is unchanged.
- New `fred_vintage_revisions()` returns per-observation revision
  summary statistics (n_vintages, first/final value, total revision,
  mean/SD of inter-vintage changes, days to final). Useful for choosing
  low-revision series for nowcasting and real-time analysis.

### Vignettes

- New vignette `multi-series-workflows`: fetch, transform, widen, plot.
- New vignette `nowcasting-with-fred`: pseudo-real-time GDP nowcasting
  using monthly indicators, with vintage-aware backtesting (pairs with
  the `nowcast` package).
- New vignette `inflation-revisions`: tracking core inflation revisions
  using `fred_real_time_panel()` aligned to FOMC SEP meeting dates.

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
  - `fred_all_vintages()` returns the full revision history.
  - `fred_real_time_panel()` returns the values that were available on
    each of a chosen set of vintage dates.
- New `fred_cache_info()` reports the cache directory, file count, total
  size, and per-file metadata. Useful for debugging stale results.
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
