E-Commerce Customer Segmentation & CLV Analysis
By Srajan Choudhary

PURPOSE
Segments customers using RFM (Recency, Frequency, Monetary) analysis, builds monthly acquisition
cohorts to study retention, and estimates Customer Lifetime Value (CLV) — identifying which customer
segments actually drive long-term revenue.

DATA SOURCE & METHODOLOGY
This sandbox environment cannot reach external data sources (e.g. Kaggle) to download a live public
e-commerce dataset. A SYNTHETIC transactional dataset was generated instead — 1,800 customers, ~3,800
orders over 24 months, with realistic patterns: a long-tail order-count distribution (~62% one-time
buyers, a small % of high-frequency repeat buyers), 10 product categories, mild festive seasonality,
and a ~6% cancellation rate. This lets the SQL/RFM/CLV METHODOLOGY be demonstrated faithfully; treat
absolute figures as illustrative of realistic e-commerce patterns, not as a real company's results.

TECHNICAL WORK BEHIND THIS WORKBOOK
- SQL (SQLite): normalized 4-table schema (customers, orders, order_items, payments), CTEs, window
  functions (NTILE for RFM quartile scoring, PARTITION BY for cohort month-index calculation).
- RFM segmentation: customers scored 1-4 on Recency/Frequency/Monetary and assigned to 6 business
  segments (Champions, Loyal, At Risk, Cannot Lose Them, Recent/New, Needs Attention).
- Cohort retention: monthly acquisition cohorts tracked across 12 months of tenure.
- CLV: historical CLV (actual revenue to date) and a simple predictive CLV extrapolation.

TABS
Segment Summary   - RFM segment revenue contribution
Cohort Retention  - month-by-month retention heatmap by acquisition cohort
CLV Analysis      - historical vs predicted CLV by segment
Monthly Trend     - revenue and order growth over 24 months
Dashboard         - all KPIs and charts in one view

