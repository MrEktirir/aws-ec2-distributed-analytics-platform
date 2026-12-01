import csv
import random
from datetime import date, timedelta
from pathlib import Path

random.seed(42)

CATEGORIES = ["Electronics", "Clothing", "Home", "Sports", "Books"]
REGIONS = ["Europe", "Asia", "North America", "South America", "Africa"]

PRODUCT_COUNT = 100
TRANSACTION_COUNT = 100_000

OUTPUT_FILE = Path("data/sales.csv")
OUTPUT_FILE.parent.mkdir(parents=True, exist_ok=True)

products = [
    {
        "product_id": f"P{i:03d}",
        "category": random.choice(CATEGORIES),
        "unit_price": round(random.uniform(5, 500), 2),
    }
    for i in range(1, PRODUCT_COUNT + 1)
]

with OUTPUT_FILE.open("w", newline="", encoding="utf-8") as file:
    writer = csv.writer(file)

    writer.writerow([
        "transaction_id",
        "product_id",
        "category",
        "region",
        "quantity",
        "unit_price",
        "transaction_date",
    ])

    for i in range(1, TRANSACTION_COUNT + 1):
        product = random.choice(products)

        writer.writerow([
            f"TX{i:06d}",
            product["product_id"],
            product["category"],
            random.choice(REGIONS),
            random.randint(1, 10),
            product["unit_price"],
            date(2026, 1, 1) + timedelta(days=random.randint(0, 330)),
        ])

print(f"Generated {TRANSACTION_COUNT:,} transactions: {OUTPUT_FILE}")