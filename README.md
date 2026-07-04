# Pricing Experimentation & Revenue Analytics System

An end-to-end experimentation analytics project that evaluates whether a new pricing and discount strategy should be rolled out.

The project combines **reproducible synthetic experiment data, SQL analytics, experiment-integrity checks, power analysis, hypothesis testing, bootstrap inference, exploratory segment analysis, and a documented business decision framework**.

Rather than treating a higher conversion rate as sufficient evidence of success, the analysis evaluates whether the Treatment strategy improves **Revenue Per Visitor (RPV)** while monitoring **Conversion Rate, Average Order Value, and Refund Rate**.

---

## Business Problem

An e-commerce company is considering a new pricing and discount strategy.

The new strategy may increase conversion by offering more aggressive discounts, but a higher conversion rate does not necessarily imply better business performance.

Larger discounts may:

- Increase the number of purchases
- Reduce realized revenue per order
- Attract lower-intent purchases
- Increase refund behavior
- Fail to improve overall revenue efficiency

The experiment therefore answers:

> **Should the company roll out the new pricing strategy based on its impact on Revenue Per Visitor, conversion behavior, and customer-outcome guardrails?**

---

## Executive Summary

The experiment contains **40,000 visitor sessions** randomly assigned to Control and Treatment groups.

| Metric | Control | Treatment | Observed Treatment Effect |
|---|---:|---:|---:|
| Visitors | 19,853 | 20,147 | — |
| Conversion Rate | 11.454% | 11.932% | +0.478 pp |
| Revenue Per Visitor | ₹145.06 | ₹143.01 | -₹2.05 |
| Average Order Value | ₹1,448.02 | ₹1,455.60 | +0.52% |
| Refund Rate | 4.749% | 5.657% | +0.908 pp |

The Treatment strategy produced a higher observed conversion rate, but the primary metric, Revenue Per Visitor, decreased.

Statistical inference showed that the observed movements in Conversion Rate, Revenue Per Visitor, and Refund Rate were inconclusive at the 5% significance level.

### Final Recommendation

> **CONTINUE EXPERIMENT — DO NOT ROLL OUT YET**

The experiment does not provide sufficient evidence that the Treatment strategy improves the primary business metric. At the same time, the analysis does not establish statistically significant harm.

A follow-up experiment should be planned around a directly specified business-relevant RPV effect and should collect sufficient data to reduce uncertainty around the primary metric.

---

## Why Revenue Per Visitor Is the Primary Metric

Conversion Rate alone can be misleading in a pricing experiment.

A strategy can increase purchases while simultaneously reducing realized revenue through larger discounts or increased refunds.

The primary metric is therefore:

### Revenue Per Visitor

```text
Revenue Per Visitor = Total Realized Net Revenue / Total Visitors
```

RPV captures the combined impact of:

- Conversion probability
- Order value
- Discount strategy
- Refund behavior
- Realized revenue

---

## Experiment Design

### Control

Existing pricing and discount strategy.

### Treatment

New pricing strategy with more aggressive discounts and a modest modeled conversion effect.

### Experiment Population

```text
Total Visitors: 40,000
Expected Allocation: 50% Control / 50% Treatment
Experiment Duration: 30 Days
Random Seed: 42
```

The experiment dataset is synthetic and reproducible.

Users are independently assigned to Control or Treatment, while baseline conversion behavior varies across device, traffic source, city tier, and new/returning-user status.

Order values are generated using a log-normal distribution to represent right-skewed transaction behavior.

---

## Metric Framework

| Metric | Role | Definition |
|---|---|---|
| Revenue Per Visitor | Primary Metric | Total realized net revenue / Total visitors |
| Conversion Rate | Secondary Metric | Converted visitors / Total visitors |
| Average Order Value | Guardrail Metric | Gross order value / Converted visitors |
| Refund Rate | Guardrail Metric | Refunded orders / Converted visitors |
| Sample Ratio Mismatch | Integrity Check | Observed vs expected experiment allocation |
| Minimum Detectable Effect | Experiment Planning | Smallest targeted effect reliably detectable at predefined alpha and power |

A maximum tolerable refund-rate deterioration of **2 percentage points** is defined as a synthetic business guardrail for the rollout decision framework.

---

## End-to-End Architecture

```text
Synthetic Experiment Generator
            |
            v
     Raw Visitor-Level CSV
            |
            v
   Data Validation Checks
            |
            v
      SQLite Database
            |
            v
  SQL Analytical Query Pack
            |
            v
 Statistical Analysis Notebook
            |
            +-----------------------------+
            |                             |
            v                             v
 Experiment Integrity              Statistical Inference
      SRM Test                  Conversion Z-Test + CI
                                      |
                                      v
                               RPV Bootstrap Inference
                                      |
                                      v
                              Refund Guardrail Analysis
                                      |
                                      v
                          Exploratory Segment Analysis
                                      |
                                      v
                           Documented Decision Framework
                                      |
                                      v
                              CONTINUE EXPERIMENT
```

---

## Data Generation

The project generates **40,000 reproducible visitor-level experiment records**.

Each row represents one visitor exposed to the experiment.

### Dataset Schema

| Column | Description |
|---|---|
| `user_id` | Unique visitor identifier |
| `experiment_group` | Control or Treatment assignment |
| `exposure_date` | Date of experiment exposure |
| `device` | Mobile, desktop, or tablet |
| `traffic_source` | Organic, paid search, social, or direct |
| `city_tier` | Tier-1, Tier-2, or Tier-3 |
| `is_new_user` | New or returning-user indicator |
| `converted` | Binary purchase outcome |
| `gross_order_value` | Order value before discount |
| `discount_pct` | Applied discount percentage |
| `net_revenue` | Realized revenue after discount and refunds |
| `refunded` | Binary refund indicator |

### Realistic Data Characteristics

The data-generation process includes:

- Independent Control/Treatment assignment
- Heterogeneous baseline conversion probabilities
- Device-level conversion effects
- Traffic-source effects
- City-tier effects
- New vs returning-user behavior
- Modest Treatment conversion effect
- Right-skewed order values using a log-normal distribution
- Different Control and Treatment discount strategies
- Refund behavior
- Zero realized revenue for refunded purchases
- Reproducibility through a fixed random seed
- Automated data-quality and business-rule validation

---

## SQL Analytics Layer

The project includes a **15-query analytical SQL pack** executed against SQLite.

The SQL analysis covers:

1. Experiment allocation
2. Overall experiment scorecard
3. Treatment lift scorecard
4. Daily exposure balance
5. Daily experiment performance
6. Cumulative experiment performance using window functions
7. Device-level performance
8. Device-level Treatment effects
9. Traffic-source Treatment effects
10. City-tier Treatment effects
11. New vs returning-user performance
12. Refund economic impact
13. Discount-band performance
14. Segment ranking using window functions
15. Final descriptive business summary

The SQL layer uses:

- Common Table Expressions (CTEs)
- Conditional aggregation
- Window functions
- `DENSE_RANK`
- Cumulative metrics
- Segment-level comparisons
- Treatment-minus-Control lift calculations
- Business KPI aggregation

All 15 analytical queries are automatically executed and validated through:

```text
scripts/run_sql_analysis.py
```

---

## Experiment Integrity: Sample Ratio Mismatch

Before analyzing experiment outcomes, the observed assignment ratio is compared with the expected 50:50 allocation.

### Hypotheses

```text
H0: Observed allocation is consistent with the planned 50:50 split.

H1: Observed allocation differs from the planned 50:50 split.
```

A Chi-Square Goodness-of-Fit Test is used.

### Result

```text
Chi-Square Statistic: 2.1609
P-Value: 0.1416
```

### Interpretation

No statistically significant Sample Ratio Mismatch was detected.

The observed allocation is consistent with the planned randomization ratio, so there is no evidence of a major allocation anomaly.

---

## Power Analysis and Minimum Detectable Effect

The experiment was planned using:

```text
Baseline Conversion Rate: 10%
Planned Absolute MDE: 1 percentage point
Significance Level: 5%
Target Power: 80%
Alternative: Two-Sided
```

### Required Sample Size

```text
Required Sample Per Group: 14,745
Required Total Sample: 29,490
```

### Actual Sample Size

```text
Control: 19,853
Treatment: 20,147
```

### Achieved Power

```text
Power for Planned 1 pp MDE: 90.16%
```

### Detectable Effect at Actual Sample Size

```text
Approximate Detectable Absolute MDE at 80% Power: 0.859 percentage points
```

The observed conversion lift of **0.478 percentage points** was smaller than the effect the experiment was originally planned to detect reliably.

The power analysis is based on the planned Conversion Rate MDE. Because Revenue Per Visitor is the primary decision metric, a follow-up experiment should be powered directly for a pre-specified business-relevant RPV effect.

---

## Conversion Rate Inference

Observed conversion rates:

```text
Control:   11.454%
Treatment: 11.932%

Absolute Lift: +0.478 percentage points
Relative Lift: +4.17%
```

A two-sided Two-Proportion Z-Test was used.

### Result

```text
Z-Statistic: 1.4877
P-Value: 0.1368

95% Confidence Interval:
[-0.152 pp, +1.108 pp]

Cohen's h:
0.0149
```

### Interpretation

The observed Treatment conversion rate is higher, but the result is not statistically significant at the 5% level.

The confidence interval includes zero, so the experiment does not establish a reliable conversion improvement.

The observed standardized effect size is small.

---

## Revenue Distribution

Visitor-level revenue is zero-inflated and right-skewed.

Most visitors do not convert, and positive transaction values contain a long right tail.

For visualization, the revenue-distribution chart excludes the top 1% of positive revenue values to improve readability.

All statistical analyses use the complete dataset.

![Positive Revenue Distribution](outputs/figures/revenue_distribution.png)

---

## Primary Metric Inference: Revenue Per Visitor

Observed Revenue Per Visitor:

```text
Control RPV:   ₹145.06
Treatment RPV: ₹143.01

Absolute Difference: -₹2.05
Relative Difference: -1.42%
```

Because the visitor-level revenue distribution is zero-inflated and right-skewed, uncertainty around the mean RPV difference is estimated using a non-parametric bootstrap.

### Bootstrap Configuration

```text
Bootstrap Iterations: 10,000
Resampling Unit: Visitor
Resampling Strategy: Independently within experiment groups
Confidence Interval: 95% Percentile Bootstrap CI
Hypothesis Test: Null-Centered Bootstrap
```

### Result

```text
Bootstrap Standard Error: ₹4.85

95% Bootstrap Confidence Interval:
[-₹11.37, +₹7.62]

Two-Sided Null-Bootstrap P-Value:
0.6752
```

### Interpretation

The confidence interval includes zero and spans both meaningful negative and positive values.

The experiment therefore does not provide sufficient evidence that the Treatment strategy either improves or harms Revenue Per Visitor.

![Bootstrap Distribution of RPV Difference](outputs/figures/rpv_bootstrap_distribution.png)

---

## Refund Guardrail Analysis

Refund Rate is evaluated among converted visitors.

Observed refund rates:

```text
Control:   4.749%
Treatment: 5.657%

Observed Difference:
+0.908 percentage points
```

### Statistical Result

```text
Z-Statistic: 1.3958
P-Value: 0.1628

95% Confidence Interval:
[-0.364 pp, +2.180 pp]
```

### Interpretation

The observed Treatment refund rate is higher, but the difference is not statistically significant at the 5% level.

The confidence interval includes zero, so the true direction of the refund-rate effect remains uncertain.

Refund Rate is conditional on conversion, which is itself a post-treatment outcome. Therefore, this guardrail comparison is interpreted cautiously rather than as a clean causal estimate for the full randomized population.

---

## Exploratory Segment Analysis

Treatment effects are explored across:

- Device
- Traffic source
- City tier
- New vs returning users

Observed segment-level RPV effects vary substantially.

Examples include:

```text
Tier-2 Users:  +₹11.71 RPV Difference
Tablet Users:   +₹5.53 RPV Difference
Social Traffic: -₹10.33 RPV Difference
Tier-3 Users:  -₹14.20 RPV Difference
```

![Exploratory Segment RPV Effects](outputs/figures/segment_rpv_effects.png)

These results are **hypothesis-generating only**.

The experiment was designed and powered for the overall Treatment comparison, not for individual segments.

Segment sample sizes are smaller, multiple segments were examined, and no multiple-testing correction was applied.

Therefore, no segment-specific rollout recommendation is made.

---

## Statistical Methods

| Analytical Question | Method |
|---|---|
| Is experiment allocation consistent with the planned ratio? | Chi-Square Goodness-of-Fit Test |
| Was the planned experiment sufficiently powered? | Two-Proportion Power Analysis |
| What conversion effect is detectable at the actual sample size? | Minimum Detectable Effect Analysis |
| Did Conversion Rate change? | Two-Proportion Z-Test |
| What is the uncertainty around Conversion Rate lift? | 95% Confidence Interval |
| How large is the standardized conversion effect? | Cohen's h |
| What is the uncertainty around RPV lift? | Non-Parametric Bootstrap Confidence Interval |
| Is the observed RPV difference inconsistent with a zero-effect null? | Null-Centered Bootstrap Test |
| Did Refund Rate change among converted visitors? | Two-Proportion Z-Test |
| Are Treatment effects different across segments? | Exploratory Segment Analysis |

---

## Decision Framework

The project uses a documented decision rule rather than selecting a recommendation based only on the direction of observed metrics.

### Ship

Recommend rollout when:

- Experiment integrity checks pass
- The primary metric shows statistically significant positive movement
- The RPV confidence interval excludes zero in the positive direction
- The refund guardrail remains within the predefined tolerance

### Do Not Ship

Reject rollout when:

- The primary metric shows statistically significant negative movement
- The RPV confidence interval excludes zero in the negative direction

### Continue Experiment

Collect additional evidence when:

- The primary metric remains inconclusive
- Confidence intervals are wide
- Secondary metrics are uncertain
- The experiment does not establish either meaningful benefit or material harm

### Current Decision

```text
CONTINUE EXPERIMENT
```

The primary metric is inconclusive, the observed conversion improvement is uncertain, and the observed refund-rate deterioration is also uncertain.

The company should not roll out the new pricing strategy based on the current evidence.

---

## Key Business Insights

- The Treatment strategy increased observed Conversion Rate by **0.478 percentage points**, but the improvement was not statistically significant.

- Revenue Per Visitor decreased by **₹2.05 (-1.42%)**, but the bootstrap confidence interval was wide and included zero.

- The Treatment refund rate increased by **0.908 percentage points**, but the difference was not statistically significant.

- The experiment passed the Sample Ratio Mismatch integrity check.

- The experiment had approximately **90% power to detect the pre-specified 1 pp Conversion Rate MDE**.

- The observed conversion lift was smaller than the experiment's approximate detectable effect at 80% power.

- Segment-level effects varied substantially but were treated as exploratory because the experiment was not powered for subgroup inference and multiple segments were examined.

- The statistically defensible business decision is to **continue experimentation rather than roll out the strategy or declare permanent failure**.

---

## Repository Structure

```text
pricing-experimentation-revenue-analytics/
│
├── data/
│   ├── raw/
│   │   └── .gitkeep
│   └── processed/
│       └── .gitkeep
│
├── docs/
│   ├── experiment_design.md
│   └── metric_definitions.md
│
├── notebooks/
│   └── pricing_experiment_analysis.ipynb
│
├── outputs/
│   ├── figures/
│   │   ├── revenue_distribution.png
│   │   ├── rpv_bootstrap_distribution.png
│   │   └── segment_rpv_effects.png
│   └── experiment_summary.csv
│
├── scripts/
│   ├── generate_data.py
│   ├── load_database.py
│   └── run_sql_analysis.py
│
├── sql/
│   ├── schema.sql
│   └── analysis_queries.sql
│
├── .gitignore
├── README.md
└── requirements.txt
```

---

## Run Locally

### 1. Clone the Repository

```bash
git clone <YOUR_REPOSITORY_URL>
cd pricing-experimentation-revenue-analytics
```

### 2. Create a Virtual Environment

```bash
python -m venv .venv
```

### 3. Activate the Environment

Windows:

```bash
.venv\Scripts\activate
```

macOS/Linux:

```bash
source .venv/bin/activate
```

### 4. Install Dependencies

```bash
pip install -r requirements.txt
```

### 5. Generate the Reproducible Experiment Dataset

```bash
python scripts/generate_data.py
```

### 6. Create the SQLite Analytics Database

```bash
python scripts/load_database.py
```

### 7. Run and Validate the SQL Analytical Query Pack

```bash
python scripts/run_sql_analysis.py
```

### 8. Open the Statistical Analysis Notebook

```bash
jupyter lab notebooks/pricing_experiment_analysis.ipynb
```

Run all notebook cells from top to bottom to reproduce the statistical analysis, figures, experiment summary, and final recommendation.

---

## Reproducibility

The synthetic experiment dataset is generated using:

```text
Random Seed: 42
```

The raw dataset and generated SQLite database are excluded from version control because both can be reproduced from the project scripts.

The repository includes:

- Data-generation logic
- Data-quality validation
- Database schema
- Database loader
- SQL analytical query pack
- SQL validation runner
- Experiment-design documentation
- Metric definitions
- Statistical analysis notebook with visible outputs
- Generated figures
- Final experiment summary

---

## Limitations

- The dataset is synthetic and does not represent real customer behavior.

- Treatment effects are intentionally modeled for portfolio and educational purposes.

- The power analysis was planned around a Conversion Rate MDE even though RPV is the primary business metric.

- A production experiment should define a business-relevant RPV effect before data collection and determine sample size directly for that primary metric.

- Average Order Value and Refund Rate are conditional on conversion, which is a post-treatment outcome. These metrics should therefore be interpreted cautiously for causal inference.

- The percentile bootstrap interval is a practical uncertainty-estimation method but is not the only available bootstrap interval procedure.

- Segment analyses are exploratory, were not pre-specified, and do not apply multiple-testing corrections.

- The experiment does not measure long-term customer retention, repeat purchases, customer lifetime value, or marketplace effects.

- The 2 percentage-point refund deterioration threshold is a synthetic business rule and is not derived from real company economics.

---

## Future Improvements

- Design the experiment around a pre-specified business-relevant RPV Minimum Detectable Effect.

- Estimate sample size directly for the primary revenue metric using simulation-based power analysis.

- Add pre-specified heterogeneous-treatment-effect hypotheses.

- Apply multiple-testing controls when evaluating confirmatory segment hypotheses.

- Add CUPED or regression adjustment for variance reduction using pre-experiment covariates.

- Evaluate long-term customer outcomes including retention and Customer Lifetime Value.

- Extend the analysis to sequential-testing or always-valid inference methods for monitored experiments.

---

## Skills Demonstrated

**Experimentation & Statistics**

A/B Testing, Experiment Design, Sample Ratio Mismatch, Hypothesis Testing, Statistical Power, Minimum Detectable Effect, Two-Proportion Z-Test, Confidence Intervals, Cohen's h, Bootstrap Inference, Practical Significance, Guardrail Metrics, Exploratory Segment Analysis

**Data Analytics**

SQL, KPI Design, Revenue Analytics, Pricing Analytics, Segmentation, Business Decision-Making, Reproducible Analysis

**Programming & Data Engineering**

Python, Pandas, NumPy, SciPy, Statsmodels, SQLite, ETL-Style Data Validation, Reproducible Data Generation

**SQL**

CTEs, Window Functions, Conditional Aggregation, Cumulative Metrics, Segment Ranking, Treatment-Control Comparisons

---

## Project Summary

This project demonstrates an end-to-end experimentation workflow:

> **Design the experiment → generate and validate reproducible data → build the SQL analytics layer → verify experiment integrity → evaluate statistical power → quantify treatment effects and uncertainty → explore segment heterogeneity responsibly → translate evidence into a business rollout recommendation.**

The final recommendation is **CONTINUE EXPERIMENT / DO NOT ROLL OUT YET** because the primary Revenue Per Visitor effect remains inconclusive and the experiment does not establish a reliable conversion improvement or material guardrail deterioration.

---

## Author

**Manan Shiva**

B.Tech Computer Science & Engineering  
Indian Institute of Information Technology Kota
