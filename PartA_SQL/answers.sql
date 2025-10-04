/* 
I WILL DEMONSTRATE FUNCTIONALITY OF THESE QUERIES USING BIGQUERY
*/


-- Q1: Attribution-ready traffic quality 
-- sessions.csv & events.csv
WITH FirstSessions AS (
    -- Identify the first session for each user to attribute their acquisition source/medium
    SELECT
        user_id,
        source,
        medium,
        started_at,
        -- Use ROW_NUMBER to find the very first session
        ROW_NUMBER() OVER(PARTITION BY user_id ORDER BY started_at ASC) as session_rank
    FROM techassessment-474021.tech_assessment.sessions
),
NewUsers AS (
    -- Filter to only new users in the last 30 days based on their first session
    SELECT
        user_id,
        source,
        medium,
        CAST(started_at AS TIMESTAMP) AS first_session_ts
    FROM FirstSessions
    WHERE
        session_rank = 1
        AND CAST(started_at AS TIMESTAMP) >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 30 DAY)
),
ActivationEvents AS (
    -- Find activation events (signup or purchase) for each user
    SELECT DISTINCT
        user_id,
        event_ts
    FROM techassessment-474021.tech_assessment.events
    WHERE event_name IN ('signup', 'purchase')
),
UserActivation AS (
    -- Determine if a new user activated within 7 days of their first session
    SELECT
        nu.user_id,
        nu.source,
        nu.medium,
        -- Check if an activation event exists within the 7-day window
        MAX(CASE
            WHEN ae.event_ts IS NOT NULL AND
                 CAST(ae.event_ts AS TIMESTAMP) <= TIMESTAMP_ADD(nu.first_session_ts, INTERVAL 7 DAY)
            THEN 1
            ELSE 0
        END) AS is_activated
    FROM NewUsers nu
    LEFT JOIN ActivationEvents ae ON nu.user_id = ae.user_id
    GROUP BY 1, 2, 3
)
-- Final aggregation and calculation
SELECT
    source,
    medium,
    COUNT(user_id) AS new_users,
    SUM(is_activated) AS activated_users,
    SAFE_DIVIDE(SUM(is_activated), COUNT(user_id)) AS activation_rate
FROM UserActivation
GROUP BY 1, 2
ORDER BY new_users DESC;


-- Q2:  Revenue by acquisition cohort
-- users.csv & orders.csv
WITH UserCohorts AS (
    -- Create monthly cohorts based on user creation date
    SELECT
        user_id,
        DATE_TRUNC(created_at, MONTH) AS cohort_month
    FROM techassessment-474021.tech_assessment.users
),
PaidOrders AS (
    -- Get revenue from paid orders and join with user cohorts
    SELECT
        uc.cohort_month,
        o.order_ts,
        o.total_usd
    FROM techassessment-474021.tech_assessment.orders AS o
    JOIN UserCohorts uc ON o.user_id = uc.user_id
    WHERE o.status = 'paid'
)
-- Aggregate revenue by cohort and month after signup
SELECT
    cohort_month,
    -- Month 1 revenue (includes remainder of signup month)
    SUM(CASE WHEN DATE_DIFF(DATE_TRUNC(order_ts, MONTH), cohort_month, MONTH) = 0 THEN total_usd ELSE 0 END) AS m1_rev,
    -- Month 2 revenue
    SUM(CASE WHEN DATE_DIFF(DATE_TRUNC(order_ts, MONTH), cohort_month, MONTH) = 1 THEN total_usd ELSE 0 END) AS m2_rev,
    -- Month 3 revenue
    SUM(CASE WHEN DATE_DIFF(DATE_TRUNC(order_ts, MONTH), cohort_month, MONTH) = 2 THEN total_usd ELSE 0 END) AS m3_rev,
    -- Cumulative 3-month revenue
    SUM(CASE WHEN DATE_DIFF(DATE_TRUNC(order_ts, MONTH), cohort_month, MONTH) BETWEEN 0 AND 2 THEN total_usd ELSE 0 END) AS cum_3mo_rev
FROM PaidOrders
GROUP BY 1
ORDER BY 1;


-- Q3: Funnel conversion
-- events.csv
WITH EventsLast14Days AS (
    -- Filter events to the relevant time window
    SELECT
        user_id,
        event_name
    FROM techassessment-474021.tech_assessment.events3
    -- Comment out due to csv data
    -- WHERE event_ts >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 14 DAY)
),
FunnelSteps AS (
    -- Identify unique users at each step of the funnel
    SELECT
        user_id,
        MAX(CASE WHEN event_name = 'page_view' THEN 1 ELSE 0 END) AS did_view,
        MAX(CASE WHEN event_name = 'add_to_cart' THEN 1 ELSE 0 END) AS did_add_to_cart,
        MAX(CASE WHEN event_name = 'purchase' THEN 1 ELSE 0 END) AS did_purchase
    FROM EventsLast14Days
    GROUP BY 1
)
-- Aggregate results into a single row
SELECT
    COUNT(DISTINCT user_id) AS visitors,
    SUM(did_add_to_cart) AS add_to_cart_users,
    SUM(did_purchase) AS purchasers,
    -- Calculate conversion rates
    SAFE_DIVIDE(SUM(did_add_to_cart), COUNT(DISTINCT user_id)) AS view_to_cart_rate,
    SAFE_DIVIDE(SUM(did_purchase), SUM(did_add_to_cart)) AS cart_to_purchase_rate,
    SAFE_DIVIDE(SUM(did_purchase), COUNT(DISTINCT user_id)) AS overall_rate
FROM FunnelSteps
WHERE did_view = 1; -- A user must have at least viewed a page to be in the funnel

-- Q4; AOV and catagory mix
-- orders.csv & order_items.csv & products.csv
WITH PaidOrderDetails AS (
    -- Get details for paid orders in the last 30 days
    SELECT
        oi.order_id,
        p.category,
        -- Calculate revenue per line item
        (oi.qty * oi.unit_price_usd) AS line_item_revenue
    FROM `techassessment-474021.tech_assessment.orders2` AS o
    JOIN `techassessment-474021.tech_assessment.order_items` AS oi ON o.order_id = oi.order_id
    JOIN `techassessment-474021.tech_assessment.products` AS p ON oi.product_id = p.product_id
    WHERE
        o.status = 'paid'
        AND CAST(o.order_ts AS TIMESTAMP) >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 30 DAY)
),
CategoryRevenue AS (
    -- Calculate total revenue per category
    SELECT
        category,
        SUM(line_item_revenue) AS category_revenue_usd
    FROM PaidOrderDetails
    GROUP BY 1
),
TotalRevenue AS (
    -- Calculate total revenue across all paid orders for AOV and percentages
    SELECT
        SUM(line_item_revenue) AS total_revenue_usd,
        COUNT(DISTINCT order_id) AS total_orders
    FROM PaidOrderDetails
)
-- Combine metrics for the final report
SELECT
    -- AOV = Total Revenue / Total Orders
    SAFE_DIVIDE(tr.total_revenue_usd, tr.total_orders) AS aov_usd,
    cr.category,
    cr.category_revenue_usd,
    -- Category Share = Category Revenue / Total Revenue
    SAFE_DIVIDE(cr.category_revenue_usd, tr.total_revenue_usd) * 100 AS category_share_pct
FROM CategoryRevenue cr, TotalRevenue tr
ORDER BY category_share_pct DESC;