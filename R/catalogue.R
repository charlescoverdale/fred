# Curated FRED series catalogue and category browser.
#
# These functions provide offline discoverability for the most-used FRED
# series and the FRED category tree. No API call is required to read the
# catalogue or the top-level categories.


#' Browse a curated catalogue of popular FRED series
#'
#' Returns a data frame of around 50 of the most widely used FRED series
#' organised by economic category. The catalogue is curated and embedded in
#' the package: no API call is made. Use it as a starting point for common
#' workflows or as a quick reference when you cannot remember a series ID.
#'
#' Filter by category, by free-text query, or both. Free-text matches against
#' the series ID, title, and description (case-insensitive substring match).
#'
#' @param category Character. Optional category filter. One of `"GDP & Output"`,
#'   `"Employment"`, `"Inflation"`, `"Interest Rates"`, `"Housing"`,
#'   `"Financial"`, `"Money & Credit"`, `"Trade & FX"`, `"Consumer"`,
#'   `"Government & Fiscal"`. Multiple categories may be passed.
#' @param query Character. Optional free-text filter (e.g. `"unemployment"`,
#'   `"mortgage"`).
#'
#' Titles and units were copied from FRED on 26 December 2026. FRED changes them
#' now and then, for instance when an index gets a new base year; [fred_info()]
#' gives them as they are now.
#'
#' @return A `fred_tbl` (a `data.frame` subclass) with columns `id`, `title`,
#'   `frequency` (`"D"`, `"W"`, `"M"`, `"Q"` or `"A"`), `units`,
#'   `seasonal_adjustment` (`"SA"` adjusted, `"SAAR"` adjusted and at an annual
#'   rate, `"NSA"` not adjusted), `category` and `description`.
#'
#' @family catalogue
#' @export
#' @examples
#' # Full catalogue
#' fred_catalogue()
#'
#' # Inflation series only
#' fred_catalogue(category = "Inflation")
#'
#' # Free-text search
#' fred_catalogue(query = "mortgage")
#'
#' # Combined
#' fred_catalogue(category = "Interest Rates", query = "treasury")
fred_catalogue <- function(category = NULL, query = NULL) {
  cat <- .fred_catalogue_data()

  if (!is.null(category)) {
    if (!is.character(category)) {
      cli::cli_abort("{.arg category} must be a character vector.")
    }
    valid_cats <- unique(cat$category)
    bad <- setdiff(category, valid_cats)
    if (length(bad)) {
      cli::cli_abort(c(
        "Unknown {.arg category} value{?s}: {.val {bad}}.",
        "i" = "Valid values: {.val {valid_cats}}."
      ))
    }
    cat <- cat[cat$category %in% category, , drop = FALSE]
  }

  if (!is.null(query)) {
    if (!is.character(query) || length(query) != 1L) {
      cli::cli_abort("{.arg query} must be a single character string.")
    }
    pat <- tolower(query)
    matches <- grepl(pat, tolower(cat$id), fixed = TRUE) |
               grepl(pat, tolower(cat$title), fixed = TRUE) |
               grepl(pat, tolower(cat$description), fixed = TRUE)
    cat <- cat[matches, , drop = FALSE]
  }

  rownames(cat) <- NULL
  new_fred_tbl(cat, query = list(
    endpoint = "catalogue",
    catalogue_filter = list(category = category, query = query)
  ))
}


#' Browse the FRED category tree
#'
#' Pretty-prints the FRED category tree. With no arguments, shows the eight
#' top-level FRED categories from a built-in static reference (no API call).
#' Pass a `category_id` to drill into its children, which asks the API each
#' time. Use this to discover where series live before listing those in a
#' category with [fred_category_series()].
#'
#' @param category_id Integer. Category to browse. Default `0` (root). The
#'   root's own children come from a static reference, with no API call.
#' @param depth Integer. How many levels deep to print. Default `1` (only
#'   immediate children). Higher values need one API call for each category
#'   printed above the last level.
#'
#' @return A `fred_tbl` of the immediate children, invisibly, whatever the
#'   `depth`.
#'
#' @family catalogue
#' @export
#' @examples
#' \donttest{
#' # Top-level categories (no API call)
#' fred_browse()
#'
#' op <- options(fred.cache_dir = tempdir())
#' try({
#'   # Drill into "National Accounts" (id 32992)
#'   fred_browse(32992)
#' })
#' options(op)
#' }
fred_browse <- function(category_id = 0L, depth = 1L) {
  category_id <- check_id(category_id, "category_id")
  if (!is.numeric(depth) || length(depth) != 1L || is.na(depth) || depth < 1) {
    cli::cli_abort("{.arg depth} must be a positive integer.")
  }

  if (category_id == 0L) {
    cats <- .fred_top_categories()
    cat("FRED top-level categories\n")
    cat("-------------------------\n")
    .print_browse_node(cats, depth = depth, indent = 1L)
    cat("\nUse fred_browse(id) to drill into a category.\n")
    return(invisible(new_fred_tbl(cats, query = list(
      endpoint = "browse", category_id = 0L
    ))))
  }

  children <- fred_category_children(category_id)
  if (nrow(children) == 0L) {
    cli::cli_inform("Category {.val {category_id}} has no children.")
    return(invisible(new_fred_tbl(children, query = list(
      endpoint = "browse", category_id = category_id
    ))))
  }

  cat(sprintf("FRED category %d children\n", category_id))
  cat("------------------------\n")
  .print_browse_node(children, depth = depth, indent = 0L)

  invisible(new_fred_tbl(children, query = list(
    endpoint = "browse", category_id = category_id, depth = depth
  )))
}


#' @noRd
.print_browse_node <- function(children, depth, indent) {
  pad <- strrep("  ", indent)
  for (i in seq_len(nrow(children))) {
    cid <- as.integer(children$id[i])
    name <- children$name[i]
    cat(sprintf("%s%6d  %s\n", pad, cid, name))
    if (depth > 1L) {
      sub <- fred_category_children(cid)
      if (nrow(sub) > 0L) {
        .print_browse_node(sub, depth = depth - 1L, indent = indent + 1L)
      }
    }
  }
  invisible(NULL)
}


#' Static FRED top-level category reference
#'
#' Eight top-level categories as documented at
#' https://fred.stlouisfed.org/categories. Embedded so `fred_browse()` works
#' offline.
#' @noRd
.fred_top_categories <- function() {
  data.frame(
    id = c(32991L, 10L, 32992L, 1L, 32455L, 32263L, 3008L, 33060L),
    name = c("Money, Banking, & Finance",
             "Population, Employment, & Labor Markets",
             "National Accounts",
             "Production & Business Activity",
             "Prices",
             "International Data",
             "U.S. Regional Data",
             "Academic Data"),
    stringsAsFactors = FALSE
  )
}


#' Curated catalogue of around 50 widely used FRED series
#'
#' Titles, frequencies, units and seasonal adjustment are FRED's own, as of
#' 26 December 2026. A live test compares them with FRED.
#' @noRd
.fred_catalogue_data <- function() {
  rows <- list(
    # GDP & Output
    c("GDP", "Gross Domestic Product",
      "Q", "Billions of Dollars", "SAAR", "GDP & Output",
      "Headline nominal GDP, from the BEA national accounts"),
    c("GDPC1", "Real Gross Domestic Product",
      "Q", "Billions of Chained 2017 Dollars", "SAAR", "GDP & Output",
      "Real GDP, the usual measure of economic growth"),
    c("GDPPOT", "Real Potential Gross Domestic Product",
      "Q", "Billions of Chained 2017 Dollars", "NSA", "GDP & Output",
      "CBO estimate of potential output, projected ten years ahead"),
    c("GDPDEF", "Gross Domestic Product: Implicit Price Deflator",
      "Q", "Index 2017=100", "SA", "GDP & Output",
      "Broad inflation measure from the national accounts"),
    c("INDPRO", "Industrial Production: Total Index",
      "M", "Index 2022=100", "SA", "GDP & Output",
      "Federal Reserve index of industrial production"),
    c("CUMFNS", "Capacity Utilization: Manufacturing (SIC)",
      "M", "Percent", "SA", "GDP & Output",
      "Federal Reserve measure of manufacturing capacity in use"),
    # Employment
    c("UNRATE", "Unemployment Rate",
      "M", "Percent", "SA", "Employment",
      "BLS headline (U-3) unemployment rate"),
    c("PAYEMS", "All Employees, Total Nonfarm",
      "M", "Thousands of Persons", "SA", "Employment",
      "Nonfarm payrolls, from the BLS employer survey"),
    c("CIVPART", "Labor Force Participation Rate",
      "M", "Percent", "SA", "Employment",
      "Share of the adult population in the labor force"),
    c("EMRATIO", "Employment-Population Ratio",
      "M", "Percent", "SA", "Employment",
      "Share of the adult population in work"),
    c("ICSA", "Initial Claims",
      "W", "Number", "SA", "Employment",
      "New claims for unemployment insurance"),
    c("JTSJOL", "Job Openings: Total Nonfarm",
      "M", "Level in Thousands", "SA", "Employment",
      "Job openings, from the BLS JOLTS survey"),
    c("AHETPI", "Average Hourly Earnings of Production and Nonsupervisory Employees, Total Private",
      "M", "Dollars per Hour", "SA", "Employment",
      "Average hourly wage, excluding managers"),
    # Inflation
    c("CPIAUCSL", "Consumer Price Index for All Urban Consumers: All Items in U.S. City Average",
      "M", "Index 1982-1984=100", "SA", "Inflation",
      "Headline CPI, seasonally adjusted"),
    c("CPILFESL", "Consumer Price Index for All Urban Consumers: All Items Less Food and Energy in U.S. City Average",
      "M", "Index 1982-1984=100", "SA", "Inflation",
      "Core CPI, seasonally adjusted"),
    c("PCEPI", "Personal Consumption Expenditures: Chain-type Price Index",
      "M", "Index 2017=100", "SA", "Inflation",
      "Headline PCE price index, used for the Fed's 2% inflation target"),
    c("PCEPILFE", "Personal Consumption Expenditures Excluding Food and Energy (Chain-Type Price Index)",
      "M", "Index 2017=100", "SA", "Inflation",
      "Core PCE price index, watched for underlying inflation"),
    c("PPIACO", "Producer Price Index by Commodity: All Commodities",
      "M", "Index 1982=100", "NSA", "Inflation",
      "Producer prices, all commodities"),
    c("T10YIE", "10-Year Breakeven Inflation Rate",
      "D", "Percent", "NSA", "Inflation",
      "Average inflation over ten years implied by Treasury and TIPS yields"),
    # Interest Rates
    c("FEDFUNDS", "Federal Funds Effective Rate",
      "M", "Percent", "NSA", "Interest Rates",
      "Effective federal funds rate, monthly average"),
    c("DFF", "Federal Funds Effective Rate",
      "D", "Percent", "NSA", "Interest Rates",
      "Effective federal funds rate, daily including weekends"),
    c("DGS3MO", "Market Yield on U.S. Treasury Securities at 3-Month Constant Maturity, Quoted on an Investment Basis",
      "D", "Percent", "NSA", "Interest Rates",
      "3-month Treasury yield"),
    c("DGS2", "Market Yield on U.S. Treasury Securities at 2-Year Constant Maturity, Quoted on an Investment Basis",
      "D", "Percent", "NSA", "Interest Rates",
      "2-year Treasury yield"),
    c("DGS10", "Market Yield on U.S. Treasury Securities at 10-Year Constant Maturity, Quoted on an Investment Basis",
      "D", "Percent", "NSA", "Interest Rates",
      "10-year Treasury yield"),
    c("DGS30", "Market Yield on U.S. Treasury Securities at 30-Year Constant Maturity, Quoted on an Investment Basis",
      "D", "Percent", "NSA", "Interest Rates",
      "30-year Treasury yield; no values from February 2002 to February 2006"),
    c("T10Y2Y", "10-Year Treasury Constant Maturity Minus 2-Year Treasury Constant Maturity",
      "D", "Percent", "NSA", "Interest Rates",
      "Slope of the yield curve; below zero before most recessions"),
    c("MORTGAGE30US", "30-Year Fixed Rate Mortgage Average in the United States",
      "W", "Percent", "NSA", "Interest Rates",
      "Freddie Mac average rate on new 30-year mortgages"),
    # Housing
    c("CSUSHPISA", "S&P Cotality Case-Shiller U.S. National Home Price Index",
      "M", "Index Jan 2000=100", "SA", "Housing",
      "Case-Shiller national house price index"),
    c("HOUST", "New Privately-Owned Housing Units Started: Total Units",
      "M", "Thousands of Units", "SAAR", "Housing",
      "New homes started, at an annual rate"),
    c("PERMIT", "New Privately-Owned Housing Units Authorized in Permit-Issuing Places: Total Units",
      "M", "Thousands of Units", "SAAR", "Housing",
      "Building permits for new homes, at an annual rate"),
    c("EXHOSLUSM495S", "Existing Home Sales",
      "M", "Number of Units", "SAAR", "Housing",
      "Existing home sales at an annual rate; FRED keeps only the latest 13 months"),
    # Financial
    c("SP500", "S&P 500",
      "D", "Index", "NSA", "Financial",
      "S&P 500 closing level; FRED keeps only the latest ten years"),
    c("VIXCLS", "CBOE Volatility Index: VIX",
      "D", "Index", "NSA", "Financial",
      "Volatility implied by S&P 500 options"),
    c("NASDAQCOM", "NASDAQ Composite",
      "D", "Index Feb 5, 1971=100", "NSA", "Financial",
      "Nasdaq Composite closing level"),
    c("NFCI", "Chicago Fed National Financial Conditions Index",
      "W", "Index", "NSA", "Financial",
      "Financial conditions, zero on average; above zero is tighter"),
    c("STLFSI4", "St. Louis Fed Financial Stress Index",
      "W", "Index", "NSA", "Financial",
      "Financial stress, zero on average; above zero is more stress"),
    # Money & Credit
    c("M2SL", "M2",
      "M", "Billions of Dollars", "SA", "Money & Credit",
      "Broad money stock"),
    c("TOTALSL", "Total Consumer Credit Owned and Securitized",
      "M", "Millions of U.S. Dollars", "SA", "Money & Credit",
      "Total consumer credit, from the Fed's G.19 release"),
    c("BUSLOANS", "Commercial and Industrial Loans, All Commercial Banks",
      "M", "Billions of U.S. Dollars", "SA", "Money & Credit",
      "Bank lending to businesses"),
    # Trade & FX
    c("BOPGSTB", "Trade Balance: Goods and Services, Balance of Payments Basis",
      "M", "Millions of Dollars", "SA", "Trade & FX",
      "Exports minus imports of goods and services"),
    c("DEXUSEU", "U.S. Dollars to Euro Spot Exchange Rate",
      "D", "U.S. Dollars to One Euro", "NSA", "Trade & FX",
      "Dollars for one euro, at noon in New York"),
    c("DEXUSUK", "U.S. Dollars to U.K. Pound Sterling Spot Exchange Rate",
      "D", "U.S. Dollars to One U.K. Pound Sterling", "NSA", "Trade & FX",
      "Dollars for one pound, at noon in New York"),
    c("DTWEXBGS", "Nominal Broad U.S. Dollar Index",
      "D", "Index Jan 2006=100", "NSA", "Trade & FX",
      "Dollar against a broad basket of currencies; higher is a stronger dollar"),
    c("DCOILWTICO", "Crude Oil Prices: West Texas Intermediate (WTI) - Cushing, Oklahoma",
      "D", "Dollars per Barrel", "NSA", "Trade & FX",
      "WTI crude oil spot price at Cushing, Oklahoma"),
    # Consumer
    c("PCE", "Personal Consumption Expenditures",
      "M", "Billions of Dollars", "SAAR", "Consumer",
      "Nominal consumer spending, at an annual rate"),
    c("RSAFS", "Advance Retail Sales: Retail Trade and Food Services",
      "M", "Millions of Dollars", "SA", "Consumer",
      "Retail and food service sales, the first estimate for each month"),
    c("UMCSENT", "University of Michigan: Consumer Sentiment",
      "M", "Index 1966:Q1=100", "NSA", "Consumer",
      "Consumer sentiment, from the University of Michigan survey"),
    c("PI", "Personal Income",
      "M", "Billions of Dollars", "SAAR", "Consumer",
      "Nominal personal income, at an annual rate"),
    # Government & Fiscal
    c("GFDEBTN", "Federal Debt: Total Public Debt",
      "Q", "Millions of Dollars", "NSA", "Government & Fiscal",
      "Total federal debt, including debt held by the government itself"),
    c("GFDEGDQ188S", "Federal Debt: Total Public Debt as Percent of Gross Domestic Product",
      "Q", "Percent of GDP", "SA", "Government & Fiscal",
      "Total federal debt as a share of GDP"),
    c("FYFSGDA188S", "Federal Surplus or Deficit [-] as Percent of Gross Domestic Product",
      "A", "Percent of GDP", "NSA", "Government & Fiscal",
      "Federal budget balance as a share of GDP; a minus is a deficit")
  )
  out <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(out) <- c("id", "title", "frequency", "units", "seasonal_adjustment",
                  "category", "description")
  out
}
