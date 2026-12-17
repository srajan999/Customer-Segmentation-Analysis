# E-Commerce Customer Segmentation and CLV Analysis

**Which customers actually drive long-term revenue?** RFM segmentation, monthly cohort retention and customer lifetime value (CLV), built in SQL (SQLite) and presented in Excel and Power BI.

> **Data note.** The dataset is synthetic. I generated it for this project: 1,800 customers and 3,786 orders over 24 months, with a long-tail order distribution (about 62% of customers buy once), 10 product categories, mild festive seasonality and a cancellation rate of about 6%. The method is what this project demonstrates. Treat absolute figures as illustrative, not as a real company's results.

![Excel dashboard](images/excel-dashboard.png)

## Headline results

1,733 of the 1,800 customers have at least one delivered order and are analysed (3,542 delivered orders, total revenue Rs. 7,042,004).

| Segment | Customers | % of customers | % of revenue | Avg revenue per customer |
|---|---|---|---|---|
| Champions | 659 | 38.0% | 71.3% | Rs. 7,620 |
| At Risk | 292 | 16.8% | 13.8% | Rs. 3,320 |
| Loyal Customers | 348 | 20.1% | 10.2% | Rs. 2,070 |
| Recent / New Customers | 293 | 16.9% | 3.3% | Rs. 784 |
| Needs Attention | 141 | 8.1% | 1.4% | Rs. 718 |

- **Revenue is concentrated.** Champions earn about 2.3 times as much per customer as the next segment (At Risk).
- **Early retention is the leak.** In 14 of 20 monthly acquisition cohorts, 20% or fewer customers were active again in month 2.
- **Predicted CLV needs care.** The simple rate-extrapolation model overstates CLV for customers with short observed tenure. The case study explains why and suggests a probabilistic model (BG/NBD with Gamma-Gamma) as the next step.

The SQL defines seven segment labels. Five are populated in this dataset: no customer is assigned to "Cannot Lose Them" or "Lost".

Full write-up: [docs/Segmentation_CLV_CaseStudy.docx](docs/Segmentation_CLV_CaseStudy.docx).

## What is in this repository

| Path | Contents |
|---|---|
| [sql/segmentation-analysis.sql](sql/segmentation-analysis.sql) | All views: valid orders, RFM scoring, segments, cohorts, CLV |
| [data/ecommerce-database.db](data/ecommerce-database.db) | SQLite database: customers, orders, order_items, payments |
| [workbooks/Segmentation_CLV_Dashboard.xlsx](workbooks/Segmentation_CLV_Dashboard.xlsx) | Results tables and charts (values pasted from the SQL output) |
| [powerbi/ecommerce-dashboard.pbix](powerbi/ecommerce-dashboard.pbix) | Power BI report |
| [docs/](docs/) | Case study (Word) and a PDF export of the Power BI report |
| [images/](images/) | Dashboard screenshots |

![Power BI dashboard](images/powerbi-dashboard.png)

## Method

- **Schema:** normalised 4-table SQLite schema (customers, orders, order_items, payments).
- **RFM:** recency, frequency and monetary value scored in quartiles with `NTILE(4)`, then mapped to business segments with rules.
- **Cohorts:** monthly acquisition cohorts tracked over 12 months with `PARTITION BY` window functions.
- **CLV:** historical CLV (actual revenue to date) and a simple predictive extrapolation.

## Run the SQL yourself

Python 3 is enough. This works on an in-memory copy, so the database file is not modified.

```python
import sqlite3

src = sqlite3.connect("data/ecommerce-database.db")
con = sqlite3.connect(":memory:")
src.backup(con)
con.executescript(open("sql/segmentation-analysis.sql", encoding="utf-8").read())

for row in con.execute("SELECT segment, COUNT(*) FROM vw_customer_segments GROUP BY segment"):
    print(row)
```

## Limits

- Synthetic data, so absolute numbers are illustrative.
- Predicted CLV is a simple extrapolation and is sensitive to short tenure.
- The Excel workbook holds pasted results. It does not recalculate from the database.

## Skills shown

SQL (CTEs, window functions, views), RFM segmentation, cohort analysis, CLV modelling and its limits, Excel and Power BI dashboards, writing up findings with caveats.

*By Srajan Choudhary.*
