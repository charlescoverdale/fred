# Browse a curated catalogue of popular FRED series

Returns a data frame of around 50 of the most widely used FRED series
organised by economic category. The catalogue is curated and embedded in
the package: no API call is made. Use it as a starting point for common
workflows or as a quick reference when you cannot remember a series ID.

## Usage

``` r
fred_catalogue(category = NULL, query = NULL)
```

## Arguments

- category:

  Character. Optional category filter. One of `"GDP & Output"`,
  `"Employment"`, `"Inflation"`, `"Interest Rates"`, `"Housing"`,
  `"Financial"`, `"Money & Credit"`, `"Trade & FX"`, `"Consumer"`,
  `"Government & Fiscal"`. Multiple categories may be passed.

- query:

  Character. Optional free-text filter (e.g. `"unemployment"`,
  `"mortgage"`).

  Titles and units were copied from FRED on 26 December 2026. FRED
  changes them now and then, for instance when an index gets a new base
  year;
  [`fred_info()`](https://charlescoverdale.github.io/fred/reference/fred_info.md)
  gives them as they are now.

## Value

A `fred_tbl` (a `data.frame` subclass) with columns `id`, `title`,
`frequency` (`"D"`, `"W"`, `"M"`, `"Q"` or `"A"`), `units`,
`seasonal_adjustment` (`"SA"` adjusted, `"SAAR"` adjusted and at an
annual rate, `"NSA"` not adjusted), `category` and `description`.

## Details

Filter by category, by free-text query, or both. Free-text matches
against the series ID, title, and description (case-insensitive
substring match).

## See also

Other catalogue:
[`fred_browse()`](https://charlescoverdale.github.io/fred/reference/fred_browse.md)

## Examples

``` r
# Full catalogue
fred_catalogue()
#> # FRED: catalogue · 51 rows
#>               id
#> 1            GDP
#> 2          GDPC1
#> 3         GDPPOT
#> 4         GDPDEF
#> 5         INDPRO
#> 6         CUMFNS
#> 7         UNRATE
#> 8         PAYEMS
#> 9        CIVPART
#> 10       EMRATIO
#> 11          ICSA
#> 12        JTSJOL
#> 13        AHETPI
#> 14      CPIAUCSL
#> 15      CPILFESL
#> 16         PCEPI
#> 17      PCEPILFE
#> 18        PPIACO
#> 19        T10YIE
#> 20      FEDFUNDS
#> 21           DFF
#> 22        DGS3MO
#> 23          DGS2
#> 24         DGS10
#> 25         DGS30
#> 26        T10Y2Y
#> 27  MORTGAGE30US
#> 28     CSUSHPISA
#> 29         HOUST
#> 30        PERMIT
#> 31 EXHOSLUSM495S
#> 32         SP500
#> 33        VIXCLS
#> 34     NASDAQCOM
#> 35          NFCI
#> 36       STLFSI4
#> 37          M2SL
#> 38       TOTALSL
#> 39      BUSLOANS
#> 40       BOPGSTB
#> 41       DEXUSEU
#> 42       DEXUSUK
#> 43      DTWEXBGS
#> 44    DCOILWTICO
#> 45           PCE
#> 46         RSAFS
#> 47       UMCSENT
#> 48            PI
#> 49       GFDEBTN
#> 50   GFDEGDQ188S
#> 51   FYFSGDA188S
#>                                                                                                   title
#> 1                                                                                Gross Domestic Product
#> 2                                                                           Real Gross Domestic Product
#> 3                                                                 Real Potential Gross Domestic Product
#> 4                                                       Gross Domestic Product: Implicit Price Deflator
#> 5                                                                    Industrial Production: Total Index
#> 6                                                             Capacity Utilization: Manufacturing (SIC)
#> 7                                                                                     Unemployment Rate
#> 8                                                                          All Employees, Total Nonfarm
#> 9                                                                        Labor Force Participation Rate
#> 10                                                                          Employment-Population Ratio
#> 11                                                                                       Initial Claims
#> 12                                                                          Job Openings: Total Nonfarm
#> 13                    Average Hourly Earnings of Production and Nonsupervisory Employees, Total Private
#> 14                         Consumer Price Index for All Urban Consumers: All Items in U.S. City Average
#> 15    Consumer Price Index for All Urban Consumers: All Items Less Food and Energy in U.S. City Average
#> 16                                            Personal Consumption Expenditures: Chain-type Price Index
#> 17                 Personal Consumption Expenditures Excluding Food and Energy (Chain-Type Price Index)
#> 18                                                   Producer Price Index by Commodity: All Commodities
#> 19                                                                     10-Year Breakeven Inflation Rate
#> 20                                                                         Federal Funds Effective Rate
#> 21                                                                         Federal Funds Effective Rate
#> 22 Market Yield on U.S. Treasury Securities at 3-Month Constant Maturity, Quoted on an Investment Basis
#> 23  Market Yield on U.S. Treasury Securities at 2-Year Constant Maturity, Quoted on an Investment Basis
#> 24 Market Yield on U.S. Treasury Securities at 10-Year Constant Maturity, Quoted on an Investment Basis
#> 25 Market Yield on U.S. Treasury Securities at 30-Year Constant Maturity, Quoted on an Investment Basis
#> 26                           10-Year Treasury Constant Maturity Minus 2-Year Treasury Constant Maturity
#> 27                                             30-Year Fixed Rate Mortgage Average in the United States
#> 28                                             S&P Cotality Case-Shiller U.S. National Home Price Index
#> 29                                               New Privately-Owned Housing Units Started: Total Units
#> 30                   New Privately-Owned Housing Units Authorized in Permit-Issuing Places: Total Units
#> 31                                                                                  Existing Home Sales
#> 32                                                                                              S&P 500
#> 33                                                                           CBOE Volatility Index: VIX
#> 34                                                                                     NASDAQ Composite
#> 35                                                      Chicago Fed National Financial Conditions Index
#> 36                                                                 St. Louis Fed Financial Stress Index
#> 37                                                                                                   M2
#> 38                                                          Total Consumer Credit Owned and Securitized
#> 39                                                Commercial and Industrial Loans, All Commercial Banks
#> 40                                         Trade Balance: Goods and Services, Balance of Payments Basis
#> 41                                                              U.S. Dollars to Euro Spot Exchange Rate
#> 42                                               U.S. Dollars to U.K. Pound Sterling Spot Exchange Rate
#> 43                                                                      Nominal Broad U.S. Dollar Index
#> 44                                  Crude Oil Prices: West Texas Intermediate (WTI) - Cushing, Oklahoma
#> 45                                                                    Personal Consumption Expenditures
#> 46                                                 Advance Retail Sales: Retail Trade and Food Services
#> 47                                                           University of Michigan: Consumer Sentiment
#> 48                                                                                      Personal Income
#> 49                                                                      Federal Debt: Total Public Debt
#> 50                                 Federal Debt: Total Public Debt as Percent of Gross Domestic Product
#> 51                                  Federal Surplus or Deficit [-] as Percent of Gross Domestic Product
#>    frequency                                   units seasonal_adjustment
#> 1          Q                     Billions of Dollars                SAAR
#> 2          Q        Billions of Chained 2017 Dollars                SAAR
#> 3          Q        Billions of Chained 2017 Dollars                 NSA
#> 4          Q                          Index 2017=100                  SA
#> 5          M                          Index 2022=100                  SA
#> 6          M                                 Percent                  SA
#> 7          M                                 Percent                  SA
#> 8          M                    Thousands of Persons                  SA
#> 9          M                                 Percent                  SA
#> 10         M                                 Percent                  SA
#> 11         W                                  Number                  SA
#> 12         M                      Level in Thousands                  SA
#> 13         M                        Dollars per Hour                  SA
#> 14         M                     Index 1982-1984=100                  SA
#> 15         M                     Index 1982-1984=100                  SA
#> 16         M                          Index 2017=100                  SA
#> 17         M                          Index 2017=100                  SA
#> 18         M                          Index 1982=100                 NSA
#> 19         D                                 Percent                 NSA
#> 20         M                                 Percent                 NSA
#> 21         D                                 Percent                 NSA
#> 22         D                                 Percent                 NSA
#> 23         D                                 Percent                 NSA
#> 24         D                                 Percent                 NSA
#> 25         D                                 Percent                 NSA
#> 26         D                                 Percent                 NSA
#> 27         W                                 Percent                 NSA
#> 28         M                      Index Jan 2000=100                  SA
#> 29         M                      Thousands of Units                SAAR
#> 30         M                      Thousands of Units                SAAR
#> 31         M                         Number of Units                SAAR
#> 32         D                                   Index                 NSA
#> 33         D                                   Index                 NSA
#> 34         D                   Index Feb 5, 1971=100                 NSA
#> 35         W                                   Index                 NSA
#> 36         W                                   Index                 NSA
#> 37         M                     Billions of Dollars                  SA
#> 38         M                Millions of U.S. Dollars                  SA
#> 39         M                Billions of U.S. Dollars                  SA
#> 40         M                     Millions of Dollars                  SA
#> 41         D                U.S. Dollars to One Euro                 NSA
#> 42         D U.S. Dollars to One U.K. Pound Sterling                 NSA
#> 43         D                      Index Jan 2006=100                 NSA
#> 44         D                      Dollars per Barrel                 NSA
#> 45         M                     Billions of Dollars                SAAR
#> 46         M                     Millions of Dollars                  SA
#> 47         M                       Index 1966:Q1=100                 NSA
#> 48         M                     Billions of Dollars                SAAR
#> 49         Q                     Millions of Dollars                 NSA
#> 50         Q                          Percent of GDP                  SA
#> 51         A                          Percent of GDP                 NSA
#>               category
#> 1         GDP & Output
#> 2         GDP & Output
#> 3         GDP & Output
#> 4         GDP & Output
#> 5         GDP & Output
#> 6         GDP & Output
#> 7           Employment
#> 8           Employment
#> 9           Employment
#> 10          Employment
#> 11          Employment
#> 12          Employment
#> 13          Employment
#> 14           Inflation
#> 15           Inflation
#> 16           Inflation
#> 17           Inflation
#> 18           Inflation
#> 19           Inflation
#> 20      Interest Rates
#> 21      Interest Rates
#> 22      Interest Rates
#> 23      Interest Rates
#> 24      Interest Rates
#> 25      Interest Rates
#> 26      Interest Rates
#> 27      Interest Rates
#> 28             Housing
#> 29             Housing
#> 30             Housing
#> 31             Housing
#> 32           Financial
#> 33           Financial
#> 34           Financial
#> 35           Financial
#> 36           Financial
#> 37      Money & Credit
#> 38      Money & Credit
#> 39      Money & Credit
#> 40          Trade & FX
#> 41          Trade & FX
#> 42          Trade & FX
#> 43          Trade & FX
#> 44          Trade & FX
#> 45            Consumer
#> 46            Consumer
#> 47            Consumer
#> 48            Consumer
#> 49 Government & Fiscal
#> 50 Government & Fiscal
#> 51 Government & Fiscal
#>                                                                    description
#> 1                         Headline nominal GDP, from the BEA national accounts
#> 2                               Real GDP, the usual measure of economic growth
#> 3                  CBO estimate of potential output, projected ten years ahead
#> 4                           Broad inflation measure from the national accounts
#> 5                               Federal Reserve index of industrial production
#> 6                     Federal Reserve measure of manufacturing capacity in use
#> 7                                         BLS headline (U-3) unemployment rate
#> 8                               Nonfarm payrolls, from the BLS employer survey
#> 9                             Share of the adult population in the labor force
#> 10                                       Share of the adult population in work
#> 11                                       New claims for unemployment insurance
#> 12                                     Job openings, from the BLS JOLTS survey
#> 13                                     Average hourly wage, excluding managers
#> 14                                           Headline CPI, seasonally adjusted
#> 15                                               Core CPI, seasonally adjusted
#> 16            Headline PCE price index, used for the Fed's 2% inflation target
#> 17                      Core PCE price index, watched for underlying inflation
#> 18                                            Producer prices, all commodities
#> 19        Average inflation over ten years implied by Treasury and TIPS yields
#> 20                               Effective federal funds rate, monthly average
#> 21                      Effective federal funds rate, daily including weekends
#> 22                                                      3-month Treasury yield
#> 23                                                       2-year Treasury yield
#> 24                                                      10-year Treasury yield
#> 25       30-year Treasury yield; no values from February 2002 to February 2006
#> 26                 Slope of the yield curve; below zero before most recessions
#> 27                           Freddie Mac average rate on new 30-year mortgages
#> 28                                     Case-Shiller national house price index
#> 29                                        New homes started, at an annual rate
#> 30                           Building permits for new homes, at an annual rate
#> 31 Existing home sales at an annual rate; FRED keeps only the latest 13 months
#> 32                 S&P 500 closing level; FRED keeps only the latest ten years
#> 33                                       Volatility implied by S&P 500 options
#> 34                                              Nasdaq Composite closing level
#> 35                Financial conditions, zero on average; above zero is tighter
#> 36                Financial stress, zero on average; above zero is more stress
#> 37                                                           Broad money stock
#> 38                          Total consumer credit, from the Fed's G.19 release
#> 39                                                  Bank lending to businesses
#> 40                                 Exports minus imports of goods and services
#> 41                                   Dollars for one euro, at noon in New York
#> 42                                  Dollars for one pound, at noon in New York
#> 43    Dollar against a broad basket of currencies; higher is a stronger dollar
#> 44                               WTI crude oil spot price at Cushing, Oklahoma
#> 45                                Nominal consumer spending, at an annual rate
#> 46            Retail and food service sales, the first estimate for each month
#> 47                  Consumer sentiment, from the University of Michigan survey
#> 48                                  Nominal personal income, at an annual rate
#> 49            Total federal debt, including debt held by the government itself
#> 50                                        Total federal debt as a share of GDP
#> 51              Federal budget balance as a share of GDP; a minus is a deficit

# Inflation series only
fred_catalogue(category = "Inflation")
#> # FRED: catalogue · 6 rows
#>         id
#> 1 CPIAUCSL
#> 2 CPILFESL
#> 3    PCEPI
#> 4 PCEPILFE
#> 5   PPIACO
#> 6   T10YIE
#>                                                                                               title
#> 1                      Consumer Price Index for All Urban Consumers: All Items in U.S. City Average
#> 2 Consumer Price Index for All Urban Consumers: All Items Less Food and Energy in U.S. City Average
#> 3                                         Personal Consumption Expenditures: Chain-type Price Index
#> 4              Personal Consumption Expenditures Excluding Food and Energy (Chain-Type Price Index)
#> 5                                                Producer Price Index by Commodity: All Commodities
#> 6                                                                  10-Year Breakeven Inflation Rate
#>   frequency               units seasonal_adjustment  category
#> 1         M Index 1982-1984=100                  SA Inflation
#> 2         M Index 1982-1984=100                  SA Inflation
#> 3         M      Index 2017=100                  SA Inflation
#> 4         M      Index 2017=100                  SA Inflation
#> 5         M      Index 1982=100                 NSA Inflation
#> 6         D             Percent                 NSA Inflation
#>                                                            description
#> 1                                    Headline CPI, seasonally adjusted
#> 2                                        Core CPI, seasonally adjusted
#> 3     Headline PCE price index, used for the Fed's 2% inflation target
#> 4               Core PCE price index, watched for underlying inflation
#> 5                                     Producer prices, all commodities
#> 6 Average inflation over ten years implied by Treasury and TIPS yields

# Free-text search
fred_catalogue(query = "mortgage")
#> # FRED: catalogue · 1 row
#>             id                                                    title
#> 1 MORTGAGE30US 30-Year Fixed Rate Mortgage Average in the United States
#>   frequency   units seasonal_adjustment       category
#> 1         W Percent                 NSA Interest Rates
#>                                         description
#> 1 Freddie Mac average rate on new 30-year mortgages

# Combined
fred_catalogue(category = "Interest Rates", query = "treasury")
#> # FRED: catalogue · 5 rows
#>       id
#> 1 DGS3MO
#> 2   DGS2
#> 3  DGS10
#> 4  DGS30
#> 5 T10Y2Y
#>                                                                                                  title
#> 1 Market Yield on U.S. Treasury Securities at 3-Month Constant Maturity, Quoted on an Investment Basis
#> 2  Market Yield on U.S. Treasury Securities at 2-Year Constant Maturity, Quoted on an Investment Basis
#> 3 Market Yield on U.S. Treasury Securities at 10-Year Constant Maturity, Quoted on an Investment Basis
#> 4 Market Yield on U.S. Treasury Securities at 30-Year Constant Maturity, Quoted on an Investment Basis
#> 5                           10-Year Treasury Constant Maturity Minus 2-Year Treasury Constant Maturity
#>   frequency   units seasonal_adjustment       category
#> 1         D Percent                 NSA Interest Rates
#> 2         D Percent                 NSA Interest Rates
#> 3         D Percent                 NSA Interest Rates
#> 4         D Percent                 NSA Interest Rates
#> 5         D Percent                 NSA Interest Rates
#>                                                             description
#> 1                                                3-month Treasury yield
#> 2                                                 2-year Treasury yield
#> 3                                                10-year Treasury yield
#> 4 30-year Treasury yield; no values from February 2002 to February 2006
#> 5           Slope of the yield curve; below zero before most recessions
```
