DROP TABLE IF EXISTS experiment_sessions;

CREATE TABLE experiment_sessions (
    user_id TEXT PRIMARY KEY,
    experiment_group TEXT NOT NULL
        CHECK (experiment_group IN ('control', 'treatment')),
    exposure_date TEXT NOT NULL,
    device TEXT NOT NULL
        CHECK (device IN ('mobile', 'desktop', 'tablet')),
    traffic_source TEXT NOT NULL
        CHECK (traffic_source IN ('organic', 'paid_search', 'social', 'direct')),
    city_tier TEXT NOT NULL
        CHECK (city_tier IN ('tier_1', 'tier_2', 'tier_3')),
    is_new_user INTEGER NOT NULL
        CHECK (is_new_user IN (0, 1)),
    converted INTEGER NOT NULL
        CHECK (converted IN (0, 1)),
    gross_order_value REAL NOT NULL
        CHECK (gross_order_value >= 0),
    discount_pct REAL NOT NULL
        CHECK (discount_pct >= 0 AND discount_pct <= 1),
    net_revenue REAL NOT NULL
        CHECK (net_revenue >= 0),
    refunded INTEGER NOT NULL
        CHECK (refunded IN (0, 1)),

    CHECK (
        converted = 1
        OR (
            gross_order_value = 0
            AND discount_pct = 0
            AND net_revenue = 0
            AND refunded = 0
        )
    ),

    CHECK (refunded = 0 OR converted = 1)
);

CREATE INDEX idx_experiment_group
ON experiment_sessions(experiment_group);

CREATE INDEX idx_exposure_date
ON experiment_sessions(exposure_date);

CREATE INDEX idx_device
ON experiment_sessions(device);

CREATE INDEX idx_traffic_source
ON experiment_sessions(traffic_source);

CREATE INDEX idx_city_tier
ON experiment_sessions(city_tier);