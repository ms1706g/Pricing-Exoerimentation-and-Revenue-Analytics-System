from pathlib import Path
import sqlite3

import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]

CSV_FILE = (
    PROJECT_ROOT
    / "data"
    / "raw"
    / "pricing_experiment.csv"
)

DATABASE_FILE = (
    PROJECT_ROOT
    / "data"
    / "processed"
    / "pricing_experiment.db"
)

SCHEMA_FILE = (
    PROJECT_ROOT
    / "sql"
    / "schema.sql"
)


def validate_source_data(df):

    required_columns = {
        "user_id",
        "experiment_group",
        "exposure_date",
        "device",
        "traffic_source",
        "city_tier",
        "is_new_user",
        "converted",
        "gross_order_value",
        "discount_pct",
        "net_revenue",
        "refunded",
    }

    missing_columns = required_columns - set(df.columns)

    if missing_columns:
        raise ValueError(
            f"Missing required columns: {missing_columns}"
        )

    if df["user_id"].duplicated().any():
        raise ValueError("Duplicate user_id values detected.")

    if df.isnull().any().any():
        raise ValueError("Missing values detected.")

    print("Source validation passed.")


def load_database():

    if not CSV_FILE.exists():
        raise FileNotFoundError(
            f"Dataset not found: {CSV_FILE}\n"
            "Run scripts/generate_data.py first."
        )

    if not SCHEMA_FILE.exists():
        raise FileNotFoundError(
            f"Schema not found: {SCHEMA_FILE}"
        )

    df = pd.read_csv(CSV_FILE)

    validate_source_data(df)

    DATABASE_FILE.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    if DATABASE_FILE.exists():
        DATABASE_FILE.unlink()

    schema_sql = SCHEMA_FILE.read_text(
        encoding="utf-8"
    )

    connection = sqlite3.connect(DATABASE_FILE)

    try:

        connection.execute("PRAGMA foreign_keys = ON;")

        connection.executescript(schema_sql)

        df.to_sql(
            "experiment_sessions",
            connection,
            if_exists="append",
            index=False,
        )

        loaded_rows = connection.execute(
            """
            SELECT COUNT(*)
            FROM experiment_sessions
            """
        ).fetchone()[0]

        unique_users = connection.execute(
            """
            SELECT COUNT(DISTINCT user_id)
            FROM experiment_sessions
            """
        ).fetchone()[0]

        if loaded_rows != len(df):
            raise ValueError(
                "Database row count does not match source dataset."
            )

        if unique_users != len(df):
            raise ValueError(
                "Database contains duplicate user identifiers."
            )

        connection.commit()

        print("=" * 60)
        print("SQLITE ANALYTICS DATABASE CREATED")
        print("=" * 60)
        print(f"Source rows: {len(df):,}")
        print(f"Loaded rows: {loaded_rows:,}")
        print(f"Unique users: {unique_users:,}")
        print(f"Database: {DATABASE_FILE}")
        print("=" * 60)

    except Exception:
        connection.rollback()
        raise

    finally:
        connection.close()


if __name__ == "__main__":
    load_database()