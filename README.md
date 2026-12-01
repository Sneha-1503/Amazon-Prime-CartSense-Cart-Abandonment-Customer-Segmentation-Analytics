# Amazon-Prime-CartSense-Cart-Abandonment-Customer-Segmentation-Analytics


# Amazon Prime Cart Abandonment Analysis

## Project Overview

This project uses simulated Amazon shopping sessions from October 2025 to identify where shoppers leave the purchase funnel, compare cart abandonment by Prime status, device, and traffic source, and estimate the value of abandoned carts.

## Tools Used

- **Microsoft Excel** for data cleaning, six PivotTables, and a dashboard with four KPIs and three charts.
- **SQLite** for calculating the metrics and verifying the Excel results.

## Data Preparation

The raw dataset contained 1,000 rows. Removing 15 duplicate sessions left 985 unique sessions. Dates and category labels were standardized, and missing categories were marked as `Unknown`. Missing and invalid cart values were excluded from the dollar calculations, while those sessions still counted toward the abandonment rate. The workbook's `Cleaning_Log` sheet documents each rule.

## Key Findings

| Metric | Result |
|---|---:|
| Purchase conversion rate | 33.7% (332 of 985 sessions) |
| Cart abandonment rate | 50.3% (336 of 668 cart sessions) |
| Abandoned cart value at risk | $22,743.88 across 320 carts with usable values |
| Average abandoned cart value | $71.07 |

The product page had the most exits by count (218). The cart stage had the highest drop-off rate (26.6% of sessions that reached it). Direct traffic accounted for the largest share of abandoned cart value ($7,836.44).

## Recommendations

1. Test a clearer path from the cart to checkout.
2. Test a simpler checkout flow for Non-Prime mobile app users.
3. Test cart reminders for shoppers from Direct traffic who abandoned high-value carts.

## Project Files

| File | Description |
|---|---|
| `Prime_Cart_Abandonment.xlsx` | Dashboard, six PivotTables, raw and cleaned data, cleaning log, and Excel–SQLite comparison |
| `queries.sql` | Commented SQLite queries used to reproduce the analysis |
| `cleaned_sessions.csv` | Cleaned dataset ready for SQL import |
| `prime_cart_sessions_RAW.csv` | Original dataset |
| `Prime_Cart_Abandonment_Summary.pdf` | One-page summary of the findings and recommendations |

## How to Reproduce the Analysis

1. Open `Prime_Cart_Abandonment.xlsx` and start on the `Dashboard` tab. The six PivotTables are grouped on the `PivotTables` tab.
2. Import `cleaned_sessions.csv` into SQLite as a table named `cart_sessions`, using the first row as column headers.
3. Run the setup statements and analysis queries in `queries.sql` in the same SQLite connection.
4. Compare the query outputs with the Excel results on the `Analysis` tab.
