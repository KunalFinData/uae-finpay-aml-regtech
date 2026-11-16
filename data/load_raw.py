import os
import pandas as pd
from sqlalchemy import create_engine, text

engine = create_engine(
    "postgresql+psycopg2://postgres:" + os.environ["NEOBANK_DB_PASSWORD"] + "@localhost:5432/aml_db"
)

# --------------------------------------------------
# Create raw schema
# --------------------------------------------------
with engine.begin() as conn:
    conn.execute(text("CREATE SCHEMA IF NOT EXISTS raw"))

print("Raw schema ready.")

# --------------------------------------------------
# IEEE-CIS Fraud Dataset
# Load only columns required for Project 4
# --------------------------------------------------
print("Loading IEEE-CIS dataset...")

ieee_columns = [
    "TransactionID",
    "TransactionDT",
    "TransactionAmt",
    "isFraud",
    "card1",
    "card2",
    "card3",
    "card4",
    "card5",
    "card6"
]

ieee_tx = pd.read_csv(
    "data/ieee_fraud/train_transaction.csv",
    usecols=ieee_columns
)

ieee_tx.to_sql(
    "ieee_fraud_transactions",
    engine,
    schema="raw",
    if_exists="replace",
    index=False,
    chunksize=10000
)

print("IEEE rows:", len(ieee_tx))

# Free IEEE dataframe memory
del ieee_tx

# --------------------------------------------------
# PaySim Dataset
# Chunked loading
# --------------------------------------------------
print("Loading PaySim dataset in chunks...")

paysim_columns = [
    "step",
    "type",
    "amount",
    "nameOrig",
    "oldbalanceOrg",
    "newbalanceOrig",
    "nameDest",
    "isFraud"
]

chunk_size = 100000
total_rows = 0
first_chunk = True

for chunk in pd.read_csv(
    "data/paysim/PS_20174392719_1491204439457_log.csv",
    usecols=paysim_columns,
    chunksize=chunk_size
):

    chunk.to_sql(
        "paysim_transactions",
        engine,
        schema="raw",
        if_exists="replace" if first_chunk else "append",
        index=False,
        chunksize=10000
    )

    total_rows += len(chunk)
    first_chunk = False

    print(f"PaySim rows loaded: {total_rows:,}")

print("PaySim rows:", total_rows)

print("SUCCESS: Both datasets loaded into PostgreSQL.")