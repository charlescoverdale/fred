# fred: Access 'Federal Reserve Economic Data'

Provides clean, tidy access to economic data from the 'Federal Reserve
Economic Data' ('FRED') API
<https://fred.stlouisfed.org/docs/api/fred/>. 'FRED' is maintained by
the 'Federal Reserve Bank of St. Louis' and contains about 850,000 time
series from 128 sources covering GDP, employment, inflation, interest
rates, trade, and more. Dedicated functions fetch series observations,
search for series, browse categories, releases, and tags, and retrieve
series metadata. Multiple series can be fetched in a single call, in
long or wide format. Server-side unit transformations (percent change,
log, etc.) and frequency aggregation are supported, with readable
transform aliases such as 'yoy_pct' and 'log_diff'. Real-time and
vintage helpers (built on 'ALFRED') return a series as it appeared on a
given date, the first-release version, every revision, or a panel of
selected vintages. The 'FRED-MD' and 'FRED-QD' research databases
(McCracken and Ng, 2016
[doi:10.1080/07350015.2015.1086655](https://doi.org/10.1080/07350015.2015.1086655)
) can be downloaded at any vintage, without an API key, with their
stationarity transformations applied. An offline curated catalogue of
around fifty popular series, NBER recession reference dates, and FOMC
meeting dates support discoverability and event-study workflows. The
default 'plot' method shades NBER recession periods. Reproducibility
helpers produce BibTeX or plain-text citations and YAML manifests with
per-object hashes. Data is cached locally for subsequent calls. This
product uses the 'FRED' API but is not endorsed or certified by the
'Federal Reserve Bank of St. Louis'.

## See also

Useful links:

- <https://charlescoverdale.github.io/fred/>

- <https://github.com/charlescoverdale/fred>

- Report bugs at <https://github.com/charlescoverdale/fred/issues>

## Author

**Maintainer**: Charles Coverdale <charlesfcoverdale@gmail.com>
([ORCID](https://orcid.org/0009-0005-0405-6153))

Authors:

- Charles Coverdale <charlesfcoverdale@gmail.com>
  ([ORCID](https://orcid.org/0009-0005-0405-6153))
