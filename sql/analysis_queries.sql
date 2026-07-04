-- ============================================================
-- PRICING EXPERIMENTATION & REVENUE ANALYTICS SYSTEM
-- ANALYTICAL QUERY PACK
-- ============================================================


-- ============================================================
-- 1. EXPERIMENT ALLOCATION
-- Purpose:
-- Validate observed sample sizes before statistical SRM testing.
-- ============================================================

SELECT
    experiment_group,
    COUNT(*) AS visitors,
    ROUND(
        100.0 * COUNT(*) / SUM(COUNT(*)) OVER (),
        2
    ) AS allocation_pct
FROM experiment_sessions
GROUP BY experiment_group
ORDER BY experiment_group;


-- ============================================================
-- 2. OVERALL EXPERIMENT SCORECARD
-- Purpose:
-- Compare primary, secondary, and guardrail metrics.
-- ============================================================

SELECT
    experiment_group,
    COUNT(*) AS visitors,
    SUM(converted) AS conversions,

    ROUND(
        100.0 * SUM(converted) / COUNT(*),
        3
    ) AS conversion_rate_pct,

    ROUND(
        SUM(net_revenue) / COUNT(*),
        2
    ) AS revenue_per_visitor,

    ROUND(
        SUM(gross_order_value)
        / NULLIF(SUM(converted), 0),
        2
    ) AS average_order_value,

    ROUND(
        100.0 * SUM(refunded)
        / NULLIF(SUM(converted), 0),
        3
    ) AS refund_rate_pct,

    ROUND(
        AVG(
            CASE
                WHEN converted = 1
                THEN discount_pct
            END
        ) * 100,
        2
    ) AS avg_discount_pct

FROM experiment_sessions
GROUP BY experiment_group
ORDER BY experiment_group;


-- ============================================================
-- 3. TREATMENT LIFT SCORECARD
-- Purpose:
-- Compute absolute and relative movement versus Control.
-- ============================================================

WITH group_metrics AS (

    SELECT
        experiment_group,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv,

        1.0 * SUM(gross_order_value)
        / NULLIF(SUM(converted), 0) AS aov,

        1.0 * SUM(refunded)
        / NULLIF(SUM(converted), 0) AS refund_rate

    FROM experiment_sessions

    GROUP BY experiment_group
),

pivoted AS (

    SELECT

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN conversion_rate
            END
        ) AS control_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN conversion_rate
            END
        ) AS treatment_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN rpv
            END
        ) AS control_rpv,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN rpv
            END
        ) AS treatment_rpv,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN aov
            END
        ) AS control_aov,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN aov
            END
        ) AS treatment_aov,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN refund_rate
            END
        ) AS control_refund_rate,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN refund_rate
            END
        ) AS treatment_refund_rate

    FROM group_metrics
)

SELECT

    ROUND(
        100 * (
            treatment_conversion
            - control_conversion
        ),
        3
    ) AS conversion_absolute_lift_pp,

    ROUND(
        100 * (
            treatment_conversion
            - control_conversion
        ) / control_conversion,
        2
    ) AS conversion_relative_lift_pct,

    ROUND(
        treatment_rpv
        - control_rpv,
        2
    ) AS rpv_absolute_lift,

    ROUND(
        100 * (
            treatment_rpv
            - control_rpv
        ) / control_rpv,
        2
    ) AS rpv_relative_lift_pct,

    ROUND(
        treatment_aov
        - control_aov,
        2
    ) AS aov_absolute_change,

    ROUND(
        100 * (
            treatment_aov
            - control_aov
        ) / control_aov,
        2
    ) AS aov_relative_change_pct,

    ROUND(
        100 * (
            treatment_refund_rate
            - control_refund_rate
        ),
        3
    ) AS refund_rate_absolute_change_pp

FROM pivoted;


-- ============================================================
-- 4. DAILY EXPOSURE BALANCE
-- Purpose:
-- Detect unusual daily assignment imbalance.
-- ============================================================

SELECT
    exposure_date,

    SUM(
        CASE
            WHEN experiment_group = 'control'
            THEN 1 ELSE 0
        END
    ) AS control_visitors,

    SUM(
        CASE
            WHEN experiment_group = 'treatment'
            THEN 1 ELSE 0
        END
    ) AS treatment_visitors,

    ROUND(
        100.0
        * SUM(
            CASE
                WHEN experiment_group = 'treatment'
                THEN 1 ELSE 0
            END
        )
        / COUNT(*),
        2
    ) AS treatment_share_pct

FROM experiment_sessions

GROUP BY exposure_date

ORDER BY exposure_date;


-- ============================================================
-- 5. DAILY EXPERIMENT PERFORMANCE
-- Purpose:
-- Track metric stability across the experiment period.
-- ============================================================

SELECT
    exposure_date,
    experiment_group,

    COUNT(*) AS visitors,

    SUM(converted) AS conversions,

    ROUND(
        100.0 * SUM(converted) / COUNT(*),
        2
    ) AS conversion_rate_pct,

    ROUND(
        SUM(net_revenue) / COUNT(*),
        2
    ) AS revenue_per_visitor,

    ROUND(
        100.0 * SUM(refunded)
        / NULLIF(SUM(converted), 0),
        2
    ) AS refund_rate_pct

FROM experiment_sessions

GROUP BY
    exposure_date,
    experiment_group

ORDER BY
    exposure_date,
    experiment_group;


-- ============================================================
-- 6. CUMULATIVE EXPERIMENT PERFORMANCE
-- Purpose:
-- Evaluate convergence and stability of cumulative KPIs.
-- ============================================================

WITH daily_metrics AS (

    SELECT
        exposure_date,
        experiment_group,
        COUNT(*) AS daily_visitors,
        SUM(converted) AS daily_conversions,
        SUM(net_revenue) AS daily_revenue

    FROM experiment_sessions

    GROUP BY
        exposure_date,
        experiment_group
),

cumulative_metrics AS (

    SELECT
        exposure_date,
        experiment_group,

        SUM(daily_visitors) OVER (
            PARTITION BY experiment_group
            ORDER BY exposure_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_visitors,

        SUM(daily_conversions) OVER (
            PARTITION BY experiment_group
            ORDER BY exposure_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_conversions,

        SUM(daily_revenue) OVER (
            PARTITION BY experiment_group
            ORDER BY exposure_date
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_revenue

    FROM daily_metrics
)

SELECT
    exposure_date,
    experiment_group,
    cumulative_visitors,

    ROUND(
        100.0 * cumulative_conversions
        / cumulative_visitors,
        3
    ) AS cumulative_conversion_rate_pct,

    ROUND(
        cumulative_revenue
        / cumulative_visitors,
        2
    ) AS cumulative_rpv

FROM cumulative_metrics

ORDER BY
    exposure_date,
    experiment_group;


-- ============================================================
-- 7. PERFORMANCE BY DEVICE
-- ============================================================

SELECT
    device,
    experiment_group,

    COUNT(*) AS visitors,

    ROUND(
        100.0 * SUM(converted) / COUNT(*),
        2
    ) AS conversion_rate_pct,

    ROUND(
        SUM(net_revenue) / COUNT(*),
        2
    ) AS revenue_per_visitor,

    ROUND(
        SUM(gross_order_value)
        / NULLIF(SUM(converted), 0),
        2
    ) AS average_order_value,

    ROUND(
        100.0 * SUM(refunded)
        / NULLIF(SUM(converted), 0),
        2
    ) AS refund_rate_pct

FROM experiment_sessions

GROUP BY
    device,
    experiment_group

ORDER BY
    device,
    experiment_group;


-- ============================================================
-- 8. DEVICE-LEVEL TREATMENT EFFECT
-- Purpose:
-- Compare Treatment-minus-Control RPV and conversion movement.
-- ============================================================

WITH segment_metrics AS (

    SELECT
        device,
        experiment_group,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv

    FROM experiment_sessions

    GROUP BY
        device,
        experiment_group
),

comparison AS (

    SELECT
        device,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN conversion_rate
            END
        ) AS control_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN conversion_rate
            END
        ) AS treatment_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN rpv
            END
        ) AS control_rpv,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN rpv
            END
        ) AS treatment_rpv

    FROM segment_metrics

    GROUP BY device
)

SELECT
    device,

    ROUND(
        100 * (
            treatment_conversion
            - control_conversion
        ),
        3
    ) AS conversion_lift_pp,

    ROUND(
        treatment_rpv
        - control_rpv,
        2
    ) AS rpv_lift,

    ROUND(
        100 * (
            treatment_rpv
            - control_rpv
        ) / control_rpv,
        2
    ) AS rpv_relative_lift_pct

FROM comparison

ORDER BY rpv_lift DESC;


-- ============================================================
-- 9. TRAFFIC SOURCE TREATMENT EFFECT
-- ============================================================

WITH segment_metrics AS (

    SELECT
        traffic_source,
        experiment_group,

        COUNT(*) AS visitors,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv

    FROM experiment_sessions

    GROUP BY
        traffic_source,
        experiment_group
),

comparison AS (

    SELECT
        traffic_source,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN visitors
            END
        ) AS control_visitors,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN visitors
            END
        ) AS treatment_visitors,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN conversion_rate
            END
        ) AS control_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN conversion_rate
            END
        ) AS treatment_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN rpv
            END
        ) AS control_rpv,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN rpv
            END
        ) AS treatment_rpv

    FROM segment_metrics

    GROUP BY traffic_source
)

SELECT
    traffic_source,
    control_visitors,
    treatment_visitors,

    ROUND(
        100 * (
            treatment_conversion
            - control_conversion
        ),
        3
    ) AS conversion_lift_pp,

    ROUND(
        treatment_rpv
        - control_rpv,
        2
    ) AS rpv_lift,

    ROUND(
        100 * (
            treatment_rpv
            - control_rpv
        ) / control_rpv,
        2
    ) AS rpv_relative_lift_pct

FROM comparison

ORDER BY rpv_lift DESC;


-- ============================================================
-- 10. CITY-TIER TREATMENT EFFECT
-- ============================================================

WITH segment_metrics AS (

    SELECT
        city_tier,
        experiment_group,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv

    FROM experiment_sessions

    GROUP BY
        city_tier,
        experiment_group
),

comparison AS (

    SELECT
        city_tier,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN conversion_rate
            END
        ) AS control_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN conversion_rate
            END
        ) AS treatment_conversion,

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN rpv
            END
        ) AS control_rpv,

        MAX(
            CASE
                WHEN experiment_group = 'treatment'
                THEN rpv
            END
        ) AS treatment_rpv

    FROM segment_metrics

    GROUP BY city_tier
)

SELECT
    city_tier,

    ROUND(
        100 * (
            treatment_conversion
            - control_conversion
        ),
        3
    ) AS conversion_lift_pp,

    ROUND(
        treatment_rpv
        - control_rpv,
        2
    ) AS rpv_lift,

    ROUND(
        100 * (
            treatment_rpv
            - control_rpv
        ) / control_rpv,
        2
    ) AS rpv_relative_lift_pct

FROM comparison

ORDER BY rpv_lift DESC;


-- ============================================================
-- 11. NEW VS RETURNING USER TREATMENT EFFECT
-- ============================================================

WITH segment_metrics AS (

    SELECT
        is_new_user,
        experiment_group,

        COUNT(*) AS visitors,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv,

        1.0 * SUM(refunded)
        / NULLIF(SUM(converted), 0) AS refund_rate

    FROM experiment_sessions

    GROUP BY
        is_new_user,
        experiment_group
)

SELECT
    CASE
        WHEN is_new_user = 1
        THEN 'new_user'
        ELSE 'returning_user'
    END AS user_type,

    experiment_group,
    visitors,

    ROUND(
        100 * conversion_rate,
        2
    ) AS conversion_rate_pct,

    ROUND(rpv, 2) AS revenue_per_visitor,

    ROUND(
        100 * refund_rate,
        2
    ) AS refund_rate_pct

FROM segment_metrics

ORDER BY
    is_new_user,
    experiment_group;


-- ============================================================
-- 12. REFUND ECONOMIC IMPACT
-- Purpose:
-- Quantify gross value lost because refunded orders realize
-- zero net revenue in the simulation.
-- ============================================================

SELECT
    experiment_group,

    COUNT(*) AS refunded_orders,

    ROUND(
        SUM(gross_order_value),
        2
    ) AS refunded_gross_order_value,

    ROUND(
        AVG(gross_order_value),
        2
    ) AS avg_refunded_order_value,

    ROUND(
        100.0 * COUNT(*)
        / SUM(COUNT(*)) OVER (),
        2
    ) AS share_of_all_refunds_pct

FROM experiment_sessions

WHERE refunded = 1

GROUP BY experiment_group

ORDER BY experiment_group;


-- ============================================================
-- 13. DISCOUNT BAND PERFORMANCE
-- Purpose:
-- Explore conversion economics among converted visitors.
-- Note:
-- This is descriptive, not causal. Discount is observed only
-- after conversion in the current synthetic data design.
-- ============================================================

SELECT

    CASE
        WHEN discount_pct < 0.08
            THEN '01_low_discount'

        WHEN discount_pct < 0.12
            THEN '02_medium_discount'

        WHEN discount_pct < 0.16
            THEN '03_high_discount'

        ELSE '04_very_high_discount'

    END AS discount_band,

    experiment_group,

    COUNT(*) AS converted_orders,

    ROUND(
        AVG(gross_order_value),
        2
    ) AS average_order_value,

    ROUND(
        AVG(net_revenue),
        2
    ) AS average_realized_revenue,

    ROUND(
        100.0 * AVG(refunded),
        2
    ) AS refund_rate_pct

FROM experiment_sessions

WHERE converted = 1

GROUP BY
    discount_band,
    experiment_group

ORDER BY
    discount_band,
    experiment_group;


-- ============================================================
-- 14. SEGMENT RANKING BY RPV
-- Purpose:
-- Demonstrate window functions and rank segments within group.
-- ============================================================

WITH segment_metrics AS (

    SELECT
        experiment_group,
        device,
        traffic_source,

        COUNT(*) AS visitors,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv

    FROM experiment_sessions

    GROUP BY
        experiment_group,
        device,
        traffic_source
),

ranked_segments AS (

    SELECT
        *,

        DENSE_RANK() OVER (
            PARTITION BY experiment_group
            ORDER BY rpv DESC
        ) AS rpv_rank

    FROM segment_metrics
)

SELECT
    experiment_group,
    rpv_rank,
    device,
    traffic_source,
    visitors,

    ROUND(
        100 * conversion_rate,
        2
    ) AS conversion_rate_pct,

    ROUND(rpv, 2) AS revenue_per_visitor

FROM ranked_segments

WHERE rpv_rank <= 5

ORDER BY
    experiment_group,
    rpv_rank;


-- ============================================================
-- 15. FINAL DESCRIPTIVE BUSINESS SUMMARY
-- Purpose:
-- Produce a compact SQL-only decision input.
-- Statistical inference remains in Python.
-- ============================================================

WITH metrics AS (

    SELECT
        experiment_group,

        COUNT(*) AS visitors,

        1.0 * SUM(converted)
        / COUNT(*) AS conversion_rate,

        1.0 * SUM(net_revenue)
        / COUNT(*) AS rpv,

        1.0 * SUM(gross_order_value)
        / NULLIF(SUM(converted), 0) AS aov,

        1.0 * SUM(refunded)
        / NULLIF(SUM(converted), 0) AS refund_rate

    FROM experiment_sessions

    GROUP BY experiment_group
),

comparison AS (

    SELECT

        MAX(
            CASE WHEN experiment_group = 'control'
            THEN conversion_rate END
        ) AS control_conversion,

        MAX(
            CASE WHEN experiment_group = 'treatment'
            THEN conversion_rate END
        ) AS treatment_conversion,

        MAX(
            CASE WHEN experiment_group = 'control'
            THEN rpv END
        ) AS control_rpv,

        MAX(
            CASE WHEN experiment_group = 'treatment'
            THEN rpv END
        ) AS treatment_rpv,

        MAX(
            CASE WHEN experiment_group = 'control'
            THEN aov END
        ) AS control_aov,

        MAX(
            CASE WHEN experiment_group = 'treatment'
            THEN aov END
        ) AS treatment_aov,

        MAX(
            CASE WHEN experiment_group = 'control'
            THEN refund_rate END
        ) AS control_refund_rate,

        MAX(
            CASE WHEN experiment_group = 'treatment'
            THEN refund_rate END
        ) AS treatment_refund_rate

    FROM metrics
)

SELECT

    CASE
        WHEN treatment_rpv > control_rpv
        THEN 'Treatment RPV is descriptively higher'
        ELSE 'Treatment RPV is descriptively lower'
    END AS primary_metric_direction,

    ROUND(
        treatment_rpv - control_rpv,
        2
    ) AS rpv_difference,

    ROUND(
        100 * (
            treatment_conversion
            - control_conversion
        ),
        3
    ) AS conversion_difference_pp,

    ROUND(
        treatment_aov - control_aov,
        2
    ) AS aov_difference,

    ROUND(
        100 * (
            treatment_refund_rate
            - control_refund_rate
        ),
        3
    ) AS refund_rate_difference_pp,

    'Statistical inference required before rollout decision'
        AS decision_status

FROM comparison;