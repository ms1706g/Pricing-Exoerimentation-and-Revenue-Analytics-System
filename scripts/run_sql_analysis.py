from pathlib import Path
import sqlite3

import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]

DATABASE_FILE = (
    PROJECT_ROOT
    / "data"
    / "processed"
    / "pricing_experiment.db"
)

QUERY_FILE = (
    PROJECT_ROOT
    / "sql"
    / "analysis_queries.sql"
)


def load_sql_statements(sql_text):
    return [
        statement.strip()
        for statement in sql_text.split(";")
        if statement.strip()
    ]


def run_sql_analysis():

    if not DATABASE_FILE.exists():
        raise FileNotFoundError(
            f"Database not found: {DATABASE_FILE}"
        )

    sql_text = QUERY_FILE.read_text(encoding="utf-8")

    statements = load_sql_statements(sql_text)

    connection = sqlite3.connect(DATABASE_FILE)

    try:

        print("=" * 60)
        print("RUNNING SQL ANALYTICAL QUERY PACK")
        print("=" * 60)

        results = []

        for query_number, statement in enumerate(
            statements,
            start=1
        ):

            result = pd.read_sql_query(
                statement,
                connection
            )

            results.append(result)

            print(
                f"Query {query_number:02d} passed "
                f"| Rows returned: {len(result):,}"
            )

        print("=" * 60)
        print(
            f"ALL {len(statements)} SQL QUERIES PASSED"
        )
        print("=" * 60)

        print("\nOVERALL EXPERIMENT SCORECARD\n")
        print(results[1].to_string(index=False))

        print("\nTREATMENT LIFT SCORECARD\n")
        print(results[2].to_string(index=False))

        print("\nFINAL DESCRIPTIVE SUMMARY\n")
        print(results[-1].to_string(index=False))

    finally:
        connection.close()


if __name__ == "__main__":
    run_sql_analysis()