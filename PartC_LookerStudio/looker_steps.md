## Dashboard Construction Process
To create the requested dashboard, I followed a structured three-part process: connecting the data sources, creating necessary calculated fields, and building the visualizations and controls.

1. Data Sources
I began by connecting the raw data to Looker Studio. I added the sessions.csv, orders.csv, and events.csv files as three separate and distinct data sources for the report.

2. Calculated Fields
Next, I enhanced two of the data sources with custom fields to enable more complex analysis:

In the orders data source, I created a field named AOV (Average Order Value) using the formula: SUM(total_usd) / COUNT_DISTINCT(order_id).

In the events data source, I created a flag named Is Activation to identify users who signed up or purchased, using the formula: CASE WHEN Event Name IN ('signup', 'purchase') THEN 1 ELSE 0 END.

3. Dashboard Build
With the data prepared, I constructed the dashboard components:

KPI Scorecards: For a high-level summary, I added four "Scorecard" charts, each set to display data from the "last 7 days":

New Users: COUNT_DISTINCT(user_id) from the sessions data.

Purchases: COUNT_DISTINCT(order_id) from the orders data, filtered for status = 'paid'.

Revenue: SUM(total_usd) from the orders data, also filtered for status = 'paid'.

AOV: The calculated AOV field from the orders data, filtered for status = 'paid'.

Time Series Chart: To show performance over time, I added a "Time series chart" to visualize daily Revenue and Purchases. This chart was configured to show the "last 28 days" and included a comparison to the "previous period" to track trends.

Funnel Visualization: I built a simple conversion funnel using three separate "Scorecard" charts to represent each step:

Visitors: The distinct count of users who triggered a page_view event.

Added to Cart: The distinct count of users who triggered an add_to_cart event.

Purchasers: The distinct count of users who triggered a purchase event.

Controls and Breakdowns: To make the dashboard interactive, I added a global Date Range Control. I also included Filter Controls for source, medium, device, and country. Finally, I added a Table chart to provide detailed breakdowns of metrics like New Users and Revenue by these dimensions.