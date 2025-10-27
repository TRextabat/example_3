# Retail Analytics Data Warehouse

Complex retail analytics pipeline with dimensional modeling, SCD Type 2, and advanced aggregations.

## Schema Layers

1. **Raw** (`raw.*`) - Unprocessed data from source systems
2. **Staging** (`staging.*`) - Cleaned and validated data
3. **Dimensional** (`dim.*`) - Dimension tables with SCD Type 2
4. **Fact** (`fact.*`) - Fact tables
5. **Analytics** (`analytics.*`) - Business metrics and KPIs

## Tables: 15 tables
## Dependencies: 18+ lineage edges

## Expected Lineage Flow

```
raw.orders → staging.orders → fact.order_lines → analytics.daily_sales
raw.products → staging.products → dim.products → analytics.product_performance
raw.customers → staging.customers → dim.customers (SCD Type 2) → analytics.customer_segments
raw.inventory → staging.inventory → fact.inventory_snapshots → analytics.stock_alerts
```

## Business Logic

- SCD Type 2 for customer dimension (track changes over time)
- Product hierarchy rollups (category → subcategory → product)
- Customer lifetime value calculations
- Inventory turnover metrics
- Sales forecasting aggregations

