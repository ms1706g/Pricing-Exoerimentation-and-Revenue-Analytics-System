from pathlib import Path

import numpy as np
import pandas as pd


# ============================================================
# CONFIGURATION
# ============================================================

SEED = 42
N_VISITORS = 40_000

PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DATA_DIR = PROJECT_ROOT / "data" / "raw"
OUTPUT_FILE = RAW_DATA_DIR / "pricing_experiment.csv"


# ============================================================
# HELPER FUNCTIONS
# ============================================================

def sigmoid(x):
    """Convert log-odds into probabilities."""
    return 1 / (1 + np.exp(-x))


def validate_dataset(df):
    """Run basic integrity and business-rule checks."""

    assert len(df) == N_VISITORS, "Unexpected number of rows."

    assert df["user_id"].is_unique, "user_id must be unique."

    assert df["experiment_group"].isin(
        ["control", "treatment"]
    ).all(), "Invalid experiment group."

    assert df["converted"].isin([0, 1]).all(), "converted must be binary."

    assert df["refunded"].isin([0, 1]).all(), "refunded must be binary."

    assert (
        df.loc[df["converted"] == 0, "gross_order_value"] == 0
    ).all(), "Non-converters cannot have order value."

    assert (
        df.loc[df["converted"] == 0, "net_revenue"] == 0
    ).all(), "Non-converters cannot generate revenue."

    assert (
        df.loc[df["converted"] == 0, "refunded"] == 0
    ).all(), "Non-converters cannot have refunds."

    assert (
        df["net_revenue"] >= 0
    ).all(), "Net revenue cannot be negative."

    assert df.isnull().sum().sum() == 0, "Dataset contains missing values."


# ============================================================
# DATA GENERATION
# ============================================================

def generate_experiment_data():

    rng = np.random.default_rng(SEED)

    # --------------------------------------------------------
    # 1. USER IDENTIFIERS
    # --------------------------------------------------------

    user_ids = [
        f"USR_{i:06d}"
        for i in range(1, N_VISITORS + 1)
    ]


    # --------------------------------------------------------
    # 2. RANDOM EXPERIMENT ASSIGNMENT
    # --------------------------------------------------------

    experiment_group = rng.choice(
        ["control", "treatment"],
        size=N_VISITORS,
        p=[0.50, 0.50]
    )


    # --------------------------------------------------------
    # 3. EXPOSURE DATE
    # --------------------------------------------------------

    experiment_start = pd.Timestamp("2025-04-01")

    exposure_day_offset = rng.integers(
        low=0,
        high=30,
        size=N_VISITORS
    )

    exposure_date = (
        experiment_start
        + pd.to_timedelta(exposure_day_offset, unit="D")
    )


    # --------------------------------------------------------
    # 4. USER SEGMENTS
    # --------------------------------------------------------

    device = rng.choice(
        ["mobile", "desktop", "tablet"],
        size=N_VISITORS,
        p=[0.62, 0.30, 0.08]
    )

    traffic_source = rng.choice(
        ["organic", "paid_search", "social", "direct"],
        size=N_VISITORS,
        p=[0.35, 0.30, 0.20, 0.15]
    )

    city_tier = rng.choice(
        ["tier_1", "tier_2", "tier_3"],
        size=N_VISITORS,
        p=[0.40, 0.35, 0.25]
    )

    is_new_user = rng.binomial(
        n=1,
        p=0.58,
        size=N_VISITORS
    )


    # --------------------------------------------------------
    # 5. BASELINE CONVERSION MODEL
    #
    # We model conversion probability using log-odds.
    #
    # Overall baseline conversion is roughly 10%.
    #
    # Segment effects create realistic heterogeneity.
    # --------------------------------------------------------

    baseline_log_odds = np.full(
        N_VISITORS,
        np.log(0.10 / 0.90)
    )


    # DEVICE EFFECTS

    baseline_log_odds += np.select(
        [
            device == "desktop",
            device == "tablet"
        ],
        [
            0.18,
            -0.15
        ],
        default=0.0
    )


    # TRAFFIC SOURCE EFFECTS

    baseline_log_odds += np.select(
        [
            traffic_source == "paid_search",
            traffic_source == "social",
            traffic_source == "direct"
        ],
        [
            0.20,
            -0.18,
            0.10
        ],
        default=0.0
    )


    # CITY TIER EFFECTS

    baseline_log_odds += np.select(
        [
            city_tier == "tier_2",
            city_tier == "tier_3"
        ],
        [
            -0.08,
            -0.18
        ],
        default=0.0
    )


    # RETURNING USERS CONVERT BETTER

    baseline_log_odds += np.where(
        is_new_user == 0,
        0.22,
        0.0
    )


    # --------------------------------------------------------
    # 6. TREATMENT EFFECT
    #
    # Treatment gives a modest conversion improvement.
    #
    # This is intentionally small enough that statistical
    # analysis is required.
    # --------------------------------------------------------

    treatment_effect = np.where(
        experiment_group == "treatment",
        0.10,
        0.0
    )

    conversion_probability = sigmoid(
        baseline_log_odds + treatment_effect
    )


    converted = rng.binomial(
        n=1,
        p=conversion_probability
    )


    # --------------------------------------------------------
    # 7. GROSS ORDER VALUE
    #
    # E-commerce order values are usually right-skewed.
    #
    # Log-normal distribution produces:
    #
    # many normal-sized orders
    # fewer expensive orders
    # --------------------------------------------------------

    gross_order_value = np.zeros(N_VISITORS)

    converted_mask = converted == 1

    n_converted = converted_mask.sum()

    generated_order_values = rng.lognormal(
        mean=np.log(1200),
        sigma=0.55,
        size=n_converted
    )


    # Slightly different purchasing behavior by segment

    generated_order_values *= np.where(
        device[converted_mask] == "desktop",
        1.08,
        1.0
    )

    generated_order_values *= np.where(
        city_tier[converted_mask] == "tier_1",
        1.06,
        1.0
    )


    gross_order_value[converted_mask] = (
        generated_order_values
    )


    # --------------------------------------------------------
    # 8. DISCOUNT STRATEGY
    #
    # Control receives lower discounts.
    #
    # Treatment receives more aggressive discounts.
    # --------------------------------------------------------

    discount_pct = np.zeros(N_VISITORS)


    control_converted = (
        (experiment_group == "control")
        & (converted == 1)
    )

    treatment_converted = (
        (experiment_group == "treatment")
        & (converted == 1)
    )


    discount_pct[control_converted] = np.clip(
        rng.normal(
            loc=0.08,
            scale=0.025,
            size=control_converted.sum()
        ),
        0.02,
        0.15
    )


    discount_pct[treatment_converted] = np.clip(
        rng.normal(
            loc=0.13,
            scale=0.03,
            size=treatment_converted.sum()
        ),
        0.05,
        0.22
    )


    # --------------------------------------------------------
    # 9. NET REVENUE BEFORE REFUNDS
    # --------------------------------------------------------

    net_revenue = (
        gross_order_value
        * (1 - discount_pct)
    )


    # --------------------------------------------------------
    # 10. REFUND MODEL
    #
    # Refund probability only applies to converted users.
    #
    # Treatment has slightly higher refund probability,
    # creating a realistic guardrail trade-off.
    # --------------------------------------------------------

    refund_probability = np.zeros(N_VISITORS)


    refund_probability[control_converted] = 0.045

    refund_probability[treatment_converted] = 0.052


    # New users slightly more likely to refund

    refund_probability += np.where(
        (converted == 1) & (is_new_user == 1),
        0.008,
        0.0
    )


    refunded = rng.binomial(
        n=1,
        p=refund_probability
    )


    # --------------------------------------------------------
    # 11. REALIZED NET REVENUE
    #
    # Refunded orders contribute zero realized revenue.
    # --------------------------------------------------------

    net_revenue = np.where(
        refunded == 1,
        0,
        net_revenue
    )


    # --------------------------------------------------------
    # 12. BUILD DATAFRAME
    # --------------------------------------------------------

    df = pd.DataFrame({

        "user_id": user_ids,

        "experiment_group": experiment_group,

        "exposure_date": exposure_date,

        "device": device,

        "traffic_source": traffic_source,

        "city_tier": city_tier,

        "is_new_user": is_new_user,

        "converted": converted,

        "gross_order_value": np.round(
            gross_order_value,
            2
        ),

        "discount_pct": np.round(
            discount_pct,
            4
        ),

        "net_revenue": np.round(
            net_revenue,
            2
        ),

        "refunded": refunded

    })


    # --------------------------------------------------------
    # 13. VALIDATE DATA
    # --------------------------------------------------------

    validate_dataset(df)


    # --------------------------------------------------------
    # 14. SAVE DATASET
    # --------------------------------------------------------

    RAW_DATA_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    df.to_csv(
        OUTPUT_FILE,
        index=False
    )


    # --------------------------------------------------------
    # 15. PRINT GENERATION SUMMARY
    # --------------------------------------------------------

    print("=" * 60)

    print("PRICING EXPERIMENT DATA GENERATED")

    print("=" * 60)

    print(f"Random seed: {SEED}")

    print(f"Visitors: {len(df):,}")

    print(
        "\nExperiment allocation:\n",
        df["experiment_group"].value_counts()
    )

    print(
        "\nConversion rates:\n",
        df.groupby("experiment_group")["converted"].mean()
    )

    print(
        "\nRevenue Per Visitor:\n",
        df.groupby("experiment_group")["net_revenue"].mean()
    )

    print(
        "\nAverage Order Value:\n",
        df[df["converted"] == 1]
        .groupby("experiment_group")["gross_order_value"]
        .mean()
    )

    print(
        "\nRefund rates among converted users:\n",
        df[df["converted"] == 1]
        .groupby("experiment_group")["refunded"]
        .mean()
    )

    print(f"\nSaved to: {OUTPUT_FILE}")

    print("=" * 60)


# ============================================================
# ENTRY POINT
# ============================================================

if __name__ == "__main__":
    generate_experiment_data()