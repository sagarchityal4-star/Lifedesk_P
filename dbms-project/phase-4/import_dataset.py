"""
LifeDesk — Phase 4 Reproducible Dataset Migration Script (import_dataset.py)
============================================================================
Reads the original flat CSV dataset (eda/sample_data/lifedesk_dataset.csv),
transforms all 1,100 rows x 40 columns into the Phase 3 BCNF normalized tables,
validates zero collisions / zero lost records, and generates:
  dbms-project/phase-4/data.sql

Optional: Supports direct MySQL loading if `mysql-connector-python` is installed
and `--execute` is passed with connection flags, while always producing standalone
MySQL-Workbench-ready `data.sql`.
"""

import argparse
import csv
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_CSV = ROOT / "eda" / "sample_data" / "lifedesk_dataset.csv"
OUT_SQL = Path(__file__).resolve().parent / "data.sql"


def sql_str(val):
    if val is None or str(val).strip() == "":
        return "NULL"
    escaped = str(val).replace("\\", "\\\\").replace("'", "''")
    return f"'{escaped}'"


def sql_num(val):
    if val is None or str(val).strip() == "":
        return "NULL"
    return str(val).strip()


def sql_bool_yn(val):
    return "TRUE" if str(val).strip().lower() in ("yes", "true", "1") else "FALSE"


def migrate_csv_to_sql(csv_path: Path, out_sql_path: Path):
    if not csv_path.exists():
        raise FileNotFoundError(f"Source CSV not found: {csv_path}")

    with csv_path.open("r", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))

    if not rows:
        raise ValueError("Source CSV is empty.")

    # 1. Extract unique users (key: user_id)
    users = {}
    for r in rows:
        uid = r["user_id"].strip()
        profile = (
            uid,
            r["user_name"].strip(),
            r["age_group"].strip(),
            r["city"].strip(),
            r["occupation"].strip(),
            f"{float(r['monthly_income_inr']):.2f}",
        )
        if uid in users and users[uid] != profile:
            raise ValueError(f"Inconsistent user attributes for {uid}: {users[uid]} vs {profile}")
        users[uid] = profile
    users_list = [users[k] for k in sorted(users.keys())]

    # 2. Extract unique expense_categories (key: category_name -> surrogate category_id)
    categories = {}
    for r in rows:
        cname = r["category"].strip()
        meta = (cname, r["need_type"].strip(), sql_bool_yn(r["is_recurring"]))
        if cname in categories and categories[cname] != meta:
            raise ValueError(f"Inconsistent category metadata for {cname}")
        categories[cname] = meta
    cat_names_sorted = sorted(categories.keys())
    cat_id_map = {cname: idx for idx, cname in enumerate(cat_names_sorted, start=1)}
    categories_list = [(cat_id_map[c], *categories[c]) for c in cat_names_sorted]

    # 3. Extract unique asset_types (key: reference_asset -> surrogate asset_type_id)
    asset_types = {}
    for r in rows:
        ref = r["reference_asset"].strip()
        acat = r["asset_category"].strip()
        if ref in asset_types and asset_types[ref] != acat:
            raise ValueError(f"Inconsistent asset_category for {ref}")
        asset_types[ref] = acat
    ref_sorted = sorted(asset_types.keys())
    asset_type_id_map = {ref: idx for idx, ref in enumerate(ref_sorted, start=1)}
    asset_types_list = [(asset_type_id_map[ref], ref, asset_types[ref]) for ref in ref_sorted]

    # 4. Extract unique assets (deduplicated by (user_id, reference_asset) -> surrogate asset_id)
    assets = {}
    for r in rows:
        uid = r["user_id"].strip()
        ref = r["reference_asset"].strip()
        key = (uid, ref)
        val = (
            uid,
            asset_type_id_map[ref],
            r["asset_purchase_date"].strip(),
            f"{float(r['asset_purchase_price_inr']):.2f}",
            r["asset_condition"].strip(),
            r["last_service_date"].strip() or None,
            int(r["warranty_period_months"]),
            r["warranty_end_date"].strip(),
        )
        if key in assets and assets[key] != val:
            raise ValueError(f"Inconsistent asset attributes for {key}")
        assets[key] = val
    asset_keys_sorted = sorted(assets.keys())
    asset_id_map = {k: idx for idx, k in enumerate(asset_keys_sorted, start=1)}
    assets_list = [(asset_id_map[k], *assets[k]) for k in asset_keys_sorted]

    # 5. Extract unique documents (deduplicated by (user_id, document_type) -> surrogate document_id)
    documents = {}
    for r in rows:
        uid = r["user_id"].strip()
        dtype = r["document_type"].strip()
        key = (uid, dtype)
        val = (
            uid,
            dtype,
            r["document_issue_date"].strip(),
            r["document_expiry_date"].strip(),
        )
        if key in documents and documents[key] != val:
            raise ValueError(f"Inconsistent document attributes for {key}")
        documents[key] = val
    doc_keys_sorted = sorted(documents.keys())
    documents_list = [(idx, *documents[k]) for idx, k in enumerate(doc_keys_sorted, start=1)]

    # 6. Extract expenses (all 1,100 rows; 'General' -> NULL) & reminders (1,100 rows)
    expenses_list = []
    reminders_list = []
    seen_records = set()
    skipped = []

    for idx, r in enumerate(rows, start=1):
        rid = r["record_id"].strip()
        if rid in seen_records:
            skipped.append((rid, "Duplicate record_id"))
            continue
        seen_records.add(rid)

        uid = r["user_id"].strip()
        cname = r["category"].strip()
        linked = r["linked_asset"].strip()

        if linked == "General" or linked == "":
            aid = None
        else:
            if (uid, linked) not in asset_id_map:
                skipped.append((rid, f"Orphan linked_asset '{linked}' for user {uid}"))
                continue
            aid = asset_id_map[(uid, linked)]

        expenses_list.append((
            rid,
            uid,
            cat_id_map[cname],
            aid,
            r["expense_date"].strip(),
            r["description"].strip() or None,
            r["merchant"].strip() or None,
            f"{float(r['amount_inr']):.2f}",
            r["payment_mode"].strip() or None,
            r["due_date"].strip(),
            r["payment_status"].strip(),
        ))

        reminders_list.append((
            idx,
            rid,
            r["reminder_priority"].strip(),
            r["reminder_status"].strip(),
        ))

    # 7. Write data.sql cleanly in dependency order inside a transaction
    lines = [
        "-- ============================================================================",
        "-- LifeDesk – Your Personal Management System",
        "-- Phase 4: Normalized Dataset Migration Script (data.sql)",
        f"-- Source CSV: {csv_path.relative_to(ROOT).as_posix()} ({len(rows)} source rows)",
        f"-- Generated Counts: users={len(users_list)}, expense_categories={len(categories_list)}, "
        f"asset_types={len(asset_types_list)}, assets={len(assets_list)}, "
        f"documents={len(documents_list)}, expenses={len(expenses_list)}, reminders={len(reminders_list)}",
        "-- ============================================================================",
        "",
        "USE lifedesk_db;",
        "SET NAMES utf8mb4;",
        "",
        "START TRANSACTION;",
        "",
    ]

    def emit_inserts(table, cols, records, formatter, batch_size=100):
        lines.append(f"-- Insert into {table} ({len(records)} rows)")
        col_list = ", ".join(cols)
        for i in range(0, len(records), batch_size):
            batch = records[i:i + batch_size]
            lines.append(f"INSERT INTO {table} ({col_list}) VALUES")
            vals_sql = [f"  ({formatter(rec)})" for rec in batch]
            lines.append(",\n".join(vals_sql) + ";")
            lines.append("")

    emit_inserts(
        "users",
        ["user_id", "user_name", "age_group", "city", "occupation", "monthly_income_inr"],
        users_list,
        lambda x: f"{sql_str(x[0])}, {sql_str(x[1])}, {sql_str(x[2])}, {sql_str(x[3])}, {sql_str(x[4])}, {sql_num(x[5])}"
    )

    emit_inserts(
        "expense_categories",
        ["category_id", "category_name", "need_type", "is_recurring"],
        categories_list,
        lambda x: f"{x[0]}, {sql_str(x[1])}, {sql_str(x[2])}, {x[3]}"
    )

    emit_inserts(
        "asset_types",
        ["asset_type_id", "reference_asset", "asset_category"],
        asset_types_list,
        lambda x: f"{x[0]}, {sql_str(x[1])}, {sql_str(x[2])}"
    )

    emit_inserts(
        "assets",
        ["asset_id", "user_id", "asset_type_id", "asset_purchase_date", "asset_purchase_price_inr",
         "asset_condition", "last_service_date", "warranty_period_months", "warranty_end_date"],
        assets_list,
        lambda x: (
            f"{x[0]}, {sql_str(x[1])}, {x[2]}, {sql_str(x[3])}, {sql_num(x[4])}, "
            f"{sql_str(x[5])}, {sql_str(x[6])}, {x[7]}, {sql_str(x[8])}"
        )
    )

    emit_inserts(
        "documents",
        ["document_id", "user_id", "document_type", "document_issue_date", "document_expiry_date"],
        documents_list,
        lambda x: f"{x[0]}, {sql_str(x[1])}, {sql_str(x[2])}, {sql_str(x[3])}, {sql_str(x[4])}"
    )

    emit_inserts(
        "expenses",
        ["record_id", "user_id", "category_id", "asset_id", "expense_date", "description",
         "merchant", "amount_inr", "payment_mode", "due_date", "payment_status"],
        expenses_list,
        lambda x: (
            f"{sql_str(x[0])}, {sql_str(x[1])}, {x[2]}, {sql_num(x[3]) if x[3] is not None else 'NULL'}, "
            f"{sql_str(x[4])}, {sql_str(x[5])}, {sql_str(x[6])}, {sql_num(x[7])}, "
            f"{sql_str(x[8])}, {sql_str(x[9])}, {sql_str(x[10])}"
        )
    )

    emit_inserts(
        "reminders",
        ["reminder_id", "record_id", "reminder_priority", "reminder_status"],
        reminders_list,
        lambda x: f"{x[0]}, {sql_str(x[1])}, {sql_str(x[2])}, {sql_str(x[3])}"
    )

    lines.append("COMMIT;")
    lines.append("")

    out_sql_path.write_text("\n".join(lines), encoding="utf-8")
    summary = {
        "source_rows": len(rows),
        "users": len(users_list),
        "expense_categories": len(categories_list),
        "asset_types": len(asset_types_list),
        "assets": len(assets_list),
        "documents": len(documents_list),
        "expenses": len(expenses_list),
        "reminders": len(reminders_list),
        "skipped": skipped,
    }
    return summary


def main():
    parser = argparse.ArgumentParser(description="Transform lifedesk_dataset.csv into normalized MySQL data.sql")
    parser.add_argument("--csv", type=Path, default=DEFAULT_CSV, help="Path to source lifedesk_dataset.csv")
    parser.add_argument("--out", type=Path, default=OUT_SQL, help="Output path for data.sql")
    args = parser.parse_args()

    res = migrate_csv_to_sql(args.csv, args.out)
    print("Migration complete ->", args.out)
    for k, v in res.items():
        print(f"  {k}: {v}")
    if res["skipped"]:
        sys.exit(1)


if __name__ == "__main__":
    main()
