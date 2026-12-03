"""
Compute the numbers your finished Power BI model should reproduce.

Mirrors the Power Query logic in /powerquery (28-year date shift, net amount,
ship status, synthetic costs/targets, market mapping) so you can validate every
checkpoint in GUIDE.md with an independent calculation.

Usage:
    python scripts/expected_values.py            # prints a markdown report
    python scripts/expected_values.py --offset 28
"""

from __future__ import annotations

import argparse
import csv
import json
import urllib.request
from collections import defaultdict
from datetime import date
from pathlib import Path

BASE_URL = "https://services.odata.org/V4/Northwind/Northwind.svc/"
DATA_DIR = Path(__file__).resolve().parent.parent / "data"
MARKET_BY_COUNTRY = {
    "USA": "North America", "Canada": "North America",
    "Mexico": "Latin America", "Brazil": "Latin America", "Argentina": "Latin America", "Venezuela": "Latin America",
}


def get_all(entity: str) -> list[dict]:
    url, rows = f"{BASE_URL}{entity}", []
    while url:
        with urllib.request.urlopen(url, timeout=60) as response:
            payload = json.load(response)
        rows.extend(payload["value"])
        url = payload.get("@odata.nextLink")
        if url and not url.startswith("http"):
            url = BASE_URL + url
    return rows


def to_date(value: str | None, offset: int) -> date | None:
    if not value:
        return None
    d = date.fromisoformat(value[:10])  # drop the "Z" WITHOUT converting time zones
    return d.replace(year=d.year + offset)


def money(x: float) -> str:
    return f"{x:,.2f}"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--offset", type=int, default=28)
    offset = parser.parse_args().offset

    orders = {o["OrderID"]: o for o in get_all("Orders")}
    details = get_all("Order_Details")
    customers = {c["CustomerID"]: c for c in get_all("Customers")}
    products = {p["ProductID"]: p for p in get_all("Products")}
    employees = {e["EmployeeID"]: e for e in get_all("Employees")}
    categories = {c["CategoryID"]: c["CategoryName"] for c in get_all("Categories")}
    costs = {int(r["ProductID"]): float(r["StandardUnitCostUSD"]) for r in csv.DictReader((DATA_DIR / "product_costs.csv").open(encoding="utf-8"))}
    targets = list(csv.DictReader((DATA_DIR / "sales_targets.csv").open(encoding="utf-8")))

    by_year = defaultdict(float); orders_by_year = defaultdict(set)
    by_product = defaultdict(float); by_employee = defaultdict(float); by_customer = defaultdict(float)
    by_market = defaultdict(float); by_category = defaultdict(float); by_fy = defaultdict(float)
    gross = net = cogs = 0.0
    negative_margin_lines = 0
    for d in details:
        o = orders[d["OrderID"]]
        od = to_date(o["OrderDate"], offset)
        line_gross = d["UnitPrice"] * d["Quantity"]
        line_net = line_gross * (1 - d["Discount"])
        line_cost = costs[d["ProductID"]] * d["Quantity"]
        gross += line_gross; net += line_net; cogs += line_cost
        negative_margin_lines += line_net < line_cost
        by_year[od.year] += line_net; orders_by_year[od.year].add(o["OrderID"])
        by_fy[od.year + 1 if od.month >= 7 else od.year] += line_net
        p = products[d["ProductID"]]
        by_product[p["ProductName"]] += line_net
        by_category[categories[p["CategoryID"]]] += line_net
        e = employees[o["EmployeeID"]]
        by_employee[f"{e['FirstName']} {e['LastName']}"] += line_net
        c = customers[o["CustomerID"]]
        by_customer[c["CompanyName"]] += line_net
        by_market[MARKET_BY_COUNTRY.get(c["Country"], "Europe")] += line_net

    shipped = [o for o in orders.values() if o["ShippedDate"]]
    late = [o for o in shipped if o["ShippedDate"] > o["RequiredDate"]]
    days_to_ship = [(to_date(o["ShippedDate"], 0) - to_date(o["OrderDate"], 0)).days for o in shipped]
    freight = sum(o["Freight"] for o in orders.values())

    first_order = {}
    for o in orders.values():
        od = to_date(o["OrderDate"], offset)
        first_order[o["CustomerID"]] = min(first_order.get(o["CustomerID"], od), od)
    new_by_year = defaultdict(int)
    for d in first_order.values():
        new_by_year[d.year] += 1

    target_by_year = defaultdict(float)
    for t in targets:
        target_by_year[int(t["MonthStart"][:4]) + offset] += float(t["TargetAmountUSD"])

    team_5 = {5, 6, 7, 9}
    steven_team = sum(
        d["UnitPrice"] * d["Quantity"] * (1 - d["Discount"])
        for d in details if orders[d["OrderID"]]["EmployeeID"] in team_5
    )
    order_dates = [to_date(o["OrderDate"], offset) for o in orders.values()]

    print(f"# Expected values (year offset = {offset})\n")
    print("| Check | Expected |\n|---|---|")
    rows = [
        ("Sales rows (order lines)", f"{len(details):,}"),
        ("Orders", f"{len(orders):,}"),
        ("Customers (all / with orders)", f"{len(customers)} / {len(first_order)}"),
        ("Products / Employees", f"{len(products)} / {len(employees)}"),
        ("Order date range (shifted)", f"{min(order_dates)} -> {max(order_dates)}"),
        ("Gross Amount (USD)", money(gross)),
        ("Discount Amount (USD)", money(gross - net)),
        ("**Sales Amount = net (USD)**", f"**{money(net)}**"),
        ("Freight (USD)", money(freight)),
        ("COGS (USD, synthetic)", money(cogs)),
        ("Gross Margin (USD)", money(net - cogs)),
        ("Gross Margin %", f"{(net - cogs) / net:.2%}"),
        ("Order lines with negative margin", f"{negative_margin_lines}"),
        ("Shipped / Late / Not shipped orders", f"{len(shipped)} / {len(late)} / {len(orders) - len(shipped)}"),
        ("On-time ship % (of shipped)", f"{(len(shipped) - len(late)) / len(shipped):.2%}"),
        ("Avg days to ship (shipped orders)", f"{sum(days_to_ship) / len(days_to_ship):.2f}"),
        ("Steven Buchanan team sales (RLS check)", money(steven_team)),
        ("Total target (USD)", money(sum(target_by_year.values()))),
    ]
    for label, value in rows:
        print(f"| {label} | {value} |")

    print("\n## By calendar year\n\n| Year | Sales | Orders | New customers | Target | Attainment |\n|---|---|---|---|---|---|")
    for y in sorted(by_year):
        attainment = by_year[y] / target_by_year[y] if target_by_year[y] else 0
        print(f"| {y} | {money(by_year[y])} | {len(orders_by_year[y])} | {new_by_year[y]} | {money(target_by_year[y])} | {attainment:.1%} |")

    print("\n## By fiscal year (starts July)\n\n| Fiscal year | Sales |\n|---|---|")
    for fy in sorted(by_fy):
        print(f"| FY{fy} | {money(by_fy[fy])} |")

    def top(title: str, data: dict, n: int = 5) -> None:
        print(f"\n## {title}\n\n| Name | Sales |\n|---|---|")
        for name, value in sorted(data.items(), key=lambda kv: -kv[1])[:n]:
            print(f"| {name} | {money(value)} |")

    top("Sales by market", by_market, 3)
    top("Sales by category", by_category, 8)
    top("Top 5 products", by_product)
    top("Sales by employee", by_employee, 9)
    top("Top 5 customers", by_customer)


if __name__ == "__main__":
    main()
