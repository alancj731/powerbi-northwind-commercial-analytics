"""
Generate the two *synthetic* CSV files the report needs but Northwind does not have:

  data/product_costs.csv   - standard unit cost per product (enables margin analysis + OLS demo)
  data/sales_targets.csv   - monthly sales targets per employee x category (enables target analysis)

Both files are derived from the public Northwind OData service with a fixed random
seed, so re-running the script reproduces the exact same files.

Dates in sales_targets.csv are in the *original Northwind calendar* (1996-1998).
Power Query shifts them by the same `pYearOffset` parameter used for orders, so the
whole model stays consistent if you ever change the offset.

Usage (Windows or Linux, Python 3.9+, standard library only):
    python scripts/generate_synthetic_data.py
"""

from __future__ import annotations

import csv
import json
import random
import urllib.request
from collections import defaultdict
from pathlib import Path

BASE_URL = "https://services.odata.org/V4/Northwind/Northwind.svc/"
OUT_DIR = Path(__file__).resolve().parent.parent / "data"
SEED = 42

# Typical cost-of-goods ratio per category (share of current list price).
CATEGORY_COST_RATIO = {
    "Beverages": 0.52,
    "Condiments": 0.58,
    "Confections": 0.55,
    "Dairy Products": 0.60,
    "Grains/Cereals": 0.62,
    "Meat/Poultry": 0.66,
    "Produce": 0.57,
    "Seafood": 0.63,
}

# Target months in the Northwind calendar: 1996-07 .. 1998-06 (24 months).
TARGET_MONTHS = [(1996, m) for m in range(7, 13)] + [(1997, m) for m in range(1, 13)] + [(1998, m) for m in range(1, 7)]
FULL_ACTUAL_MONTHS = TARGET_MONTHS[:-2]  # 1998-05 is partial and 1998-06 has no orders


def get_all(entity: str) -> list[dict]:
    """Read an OData entity set, following server-driven paging (@odata.nextLink)."""
    url, rows = f"{BASE_URL}{entity}", []
    while url:
        with urllib.request.urlopen(url, timeout=60) as response:
            payload = json.load(response)
        rows.extend(payload["value"])
        url = payload.get("@odata.nextLink")
        if url and not url.startswith("http"):
            url = BASE_URL + url
    return rows


def build_product_costs(products: list[dict], categories: dict[int, str], rng: random.Random) -> list[dict]:
    rows = []
    for p in sorted(products, key=lambda x: x["ProductID"]):
        category = categories[p["CategoryID"]]
        ratio = CATEGORY_COST_RATIO[category] + rng.uniform(-0.06, 0.06)
        rows.append(
            {
                "ProductID": p["ProductID"],
                "ProductName": p["ProductName"],
                "StandardUnitCostUSD": f"{p['UnitPrice'] * ratio:.2f}",
                "CostRatioOfListPrice": f"{ratio:.4f}",
            }
        )
    return rows


def build_targets(orders: list[dict], details: list[dict], products: list[dict], rng: random.Random) -> list[dict]:
    order_by_id = {o["OrderID"]: o for o in orders}
    category_by_product = {p["ProductID"]: p["CategoryID"] for p in products}

    actual = defaultdict(float)  # (employee, category, (year, month)) -> net sales
    for d in details:
        o = order_by_id[d["OrderID"]]
        year, month = int(o["OrderDate"][:4]), int(o["OrderDate"][5:7])
        key = (o["EmployeeID"], category_by_product[d["ProductID"]], (year, month))
        actual[key] += d["UnitPrice"] * d["Quantity"] * (1 - d["Discount"])

    employees = sorted({o["EmployeeID"] for o in orders})
    category_ids = sorted({p["CategoryID"] for p in products})
    rows = []
    for e in employees:
        for c in category_ids:
            series = [actual.get((e, c, ym), 0.0) for ym in FULL_ACTUAL_MONTHS]
            average = sum(series) / len(series)
            if average == 0:
                continue
            for i, (year, month) in enumerate(TARGET_MONTHS):
                prior = [actual.get((e, c, ym), 0.0) for ym in TARGET_MONTHS[max(0, i - 3):i]]
                trailing = sum(prior) / len(prior) if prior else average
                target = (0.5 * trailing + 0.5 * average) * 1.08 * rng.uniform(0.92, 1.12)
                rows.append(
                    {
                        "MonthStart": f"{year:04d}-{month:02d}-01",
                        "EmployeeID": e,
                        "CategoryID": c,
                        "TargetAmountUSD": f"{max(50, round(target / 10) * 10):.0f}",
                    }
                )
    return rows


def write_csv(path: Path, rows: list[dict]) -> None:
    with path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)
    print(f"wrote {len(rows):>5} rows -> {path}")


def main() -> None:
    rng = random.Random(SEED)
    print("Downloading Northwind entities ...")
    orders = get_all("Orders")
    details = get_all("Order_Details")
    products = get_all("Products")
    categories = {c["CategoryID"]: c["CategoryName"] for c in get_all("Categories")}

    OUT_DIR.mkdir(exist_ok=True)
    write_csv(OUT_DIR / "product_costs.csv", build_product_costs(products, categories, rng))
    write_csv(OUT_DIR / "sales_targets.csv", build_targets(orders, details, products, rng))


if __name__ == "__main__":
    main()
