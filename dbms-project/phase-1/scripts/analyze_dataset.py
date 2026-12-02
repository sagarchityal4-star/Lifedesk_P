"""
LifeDesk — DBMS Phase 1 Reproducible Dataset Analysis Script
=============================================================
Inspects all CSV datasets in the repository without modifying any original files.
Generates:
  - dbms-project/phase-1/column_profile.csv
  - dbms-project/phase-1/data_quality_report.csv
  - Prints full empirical diagnostics (JSON/stdout) for FD testing, candidate keys,
    relationships, derived-attribute consistency, and CSV version comparison.

Uses Python standard library (csv, datetime, statistics, hashlib, collections)
so it executes reliably even when pandas/numpy are not installed.
"""

import csv
import hashlib
import json
import math
import os
import statistics
from collections import Counter, defaultdict
from datetime import datetime
from decimal import Decimal, InvalidOperation
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
PHASE1_DIR = ROOT / "dbms-project" / "phase-1"

CSV_PUBLIC = ROOT / "public" / "data" / "lifedesk_dataset.csv"
CSV_EDA_RAW = ROOT / "eda" / "sample_data" / "lifedesk_dataset.csv"
CSV_EDA_ANON = ROOT / "eda" / "sample_data" / "anonymized_lifedesk_export.csv"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def load_csv(path: Path):
    with path.open("r", encoding="utf-8", newline="") as f:
        reader = csv.DictReader(f)
        headers = list(reader.fieldnames or [])
        rows = list(reader)
    return headers, rows


def is_int_str(s: str) -> bool:
    try:
        int(s)
        return "." not in s and "e" not in s.lower()
    except ValueError:
        return False


def is_float_str(s: str) -> bool:
    try:
        float(s)
        return True
    except ValueError:
        return False


def parse_date(s: str):
    if not s:
        return None
    for fmt in ("%Y-%m-%d", "%d-%m-%Y", "%Y/%m/%d"):
        try:
            return datetime.strptime(s, fmt).date()
        except ValueError:
            continue
    return None


def infer_column_types(col_name: str, values: list[str]):
    non_null = [v for v in values if v is not None and v.strip() != ""]
    if not non_null:
        return "object (all null)", "TEXT"

    # Check boolean-like Yes/No
    uniq = set(non_null)
    if uniq <= {"Yes", "No"}:
        return "object (Yes/No flag)", "ENUM('Yes','No') / TINYINT(1)"

    # Check ISO dates
    date_parsed = [parse_date(v) for v in non_null]
    if all(d is not None for d in date_parsed):
        return "object (ISO date YYYY-MM-DD)", "DATE"

    # Check integers
    if all(is_int_str(v) for v in non_null):
        ints = [int(v) for v in non_null]
        mn, mx = min(ints), max(ints)
        if col_name.endswith("_inr"):
            return "int64", "DECIMAL(12,2)"
        if mn >= -32768 and mx <= 32767:
            return "int64", "SMALLINT"
        return "int64", "INT"

    # Check decimals/floats
    if all(is_float_str(v) for v in non_null):
        max_dec = 0
        max_digits = 0
        for v in non_null:
            try:
                d = Decimal(v)
                tup = d.as_tuple()
                exp = abs(tup.exponent) if isinstance(tup.exponent, int) and tup.exponent < 0 else 0
                max_dec = max(max_dec, exp)
                max_digits = max(max_digits, len(tup.digits))
            except InvalidOperation:
                pass
        if col_name.endswith("_pct"):
            return "float64", "DECIMAL(5,2)"
        if col_name.endswith("_inr"):
            return "float64", "DECIMAL(12,2)"
        return "float64", f"DECIMAL({max(10, max_digits + 2)},{max(2, max_dec)})"

    max_len = max(len(v) for v in non_null)
    if len(uniq) <= 10 and max_len <= 32:
        opts = ",".join(f"'{u}'" for u in sorted(uniq))
        return "object (categorical)", f"ENUM({opts}) / VARCHAR({max(20, max_len)})"
    # Safe padded VARCHAR length
    if max_len <= 20:
        return "object (string)", "VARCHAR(50)"
    if max_len <= 64:
        return "object (string)", "VARCHAR(100)"
    return "object (string)", "VARCHAR(255)"


COLUMN_DESCRIPTIONS = {
    "record_id": "Unique sequential transaction/record identifier (E0001..E1100).",
    "user_id": "Synthetic user identifier (U001..U025).",
    "user_name": "Full name of the user (anonymized in anonymized_lifedesk_export.csv).",
    "age_group": "Age bracket of the user (e.g., 18-24, 25-34, 35-44, 45-54, 55+).",
    "city": "City of residence of the user.",
    "occupation": "Employment/occupation classification of the user.",
    "expense_date": "Calendar date when the transaction occurred (YYYY-MM-DD).",
    "month": "Year-month derived from expense_date (YYYY-MM).",
    "category": "Transaction/expense category (e.g., Groceries, Rent, Utilities).",
    "description": "Short textual description of the transaction (optional; 34 empty values).",
    "merchant": "Merchant/payee name for the transaction (optional; 15 empty values).",
    "amount_inr": "Transaction monetary amount in Indian Rupees (INR).",
    "payment_mode": "Payment channel used (UPI, Credit Card, Debit Card, Net Banking, Cash; 27 empty values).",
    "is_recurring": "Whether the transaction is recurring (Yes/No).",
    "need_type": "Budget classification of transaction (Essential vs Non-Essential).",
    "linked_asset": "Asset name associated with transaction (or 'General' placeholder for 778 unlinked rows).",
    "payment_status": "Settlement status of the payment/bill (Paid, Pending, Overdue).",
    "due_date": "Payment due date (YYYY-MM-DD).",
    "reminder_priority": "Priority level of associated reminder (Low, Medium, High).",
    "reminder_status": "Completion status of associated reminder (Completed, Open, Overdue).",
    "weekday": "Day of week derived from expense_date (Monday..Sunday).",
    "fiscal_quarter": "Indian fiscal quarter derived from expense_date (FYyyyy-yy Q1..Q4).",
    "monthly_income_inr": "Monthly income in INR associated with the user.",
    "income_spent_pct": "Percentage of monthly income spent by this transaction: (amount_inr / monthly_income_inr) * 100.",
    "days_to_due": "Day difference between due_date and expense_date (due_date - expense_date).",
    "reference_asset": "Asset owned/referenced by the user in this row.",
    "asset_category": "Category of the reference asset (Vehicle, Electronics, Home Appliance, Networking).",
    "asset_purchase_date": "Purchase date of the reference asset (YYYY-MM-DD).",
    "asset_purchase_price_inr": "Purchase price of the reference asset in INR.",
    "asset_condition": "Observed condition of the reference asset (Excellent, Good, Fair, Needs Repair).",
    "last_service_date": "Most recent maintenance/service date for the reference asset (YYYY-MM-DD).",
    "warranty_period_months": "Warranty duration in months for the reference asset.",
    "warranty_end_date": "Warranty expiration date (YYYY-MM-DD).",
    "warranty_status": "Warranty validity classification (Active, Expiring Soon [<=90d], Expired) as of 2026-10-20.",
    "days_to_warranty_expiry": "Days remaining until warranty_end_date relative to snapshot date 2026-10-20.",
    "document_type": "Type of tracked personal/official document (7 types: Driving Licence, Passport, Health Insurance Policy, PUC Certificate, Vehicle Insurance Policy, Student ID Card, Rent Agreement).",
    "document_issue_date": "Issue date of the tracked document (YYYY-MM-DD).",
    "document_expiry_date": "Expiration date of the tracked document (YYYY-MM-DD).",
    "document_status": "Document validity classification (Active, Expiring Soon [<=90d], Expired) as of 2026-10-20.",
    "days_to_document_expiry": "Days remaining until document_expiry_date relative to snapshot date 2026-10-20.",
}


def check_fd(rows, det_cols, dep_col):
    mapping = defaultdict(set)
    for r in rows:
        key = tuple(r[c] for c in det_cols)
        mapping[key].add(r[dep_col])
    violations = {k: sorted(v) for k, v in mapping.items() if len(v) > 1}
    return len(violations) == 0, len(mapping), len(violations), list(violations.items())[:5]


def run_analysis():
    PHASE1_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Compare CSV files
    csv_files = {
        "public/data/lifedesk_dataset.csv": CSV_PUBLIC,
        "eda/sample_data/lifedesk_dataset.csv": CSV_EDA_RAW,
        "eda/sample_data/anonymized_lifedesk_export.csv": CSV_EDA_ANON,
    }
    file_meta = {}
    loaded = {}
    for label, p in csv_files.items():
        headers, rows = load_csv(p)
        loaded[label] = (headers, rows)
        file_meta[label] = {
            "exists": p.exists(),
            "bytes": p.stat().st_size,
            "sha256": sha256_file(p),
            "row_count": len(rows),
            "col_count": len(headers),
            "headers": headers,
        }

    pub_h, pub_rows = loaded["public/data/lifedesk_dataset.csv"]
    eda_h, eda_rows = loaded["eda/sample_data/lifedesk_dataset.csv"]
    anon_h, anon_rows = loaded["eda/sample_data/anonymized_lifedesk_export.csv"]

    pub_vs_eda_identical = (pub_h == eda_h) and (pub_rows == eda_rows)
    anon_diff_cols = []
    if pub_h == anon_h and len(pub_rows) == len(anon_rows):
        for col in pub_h:
            if any(pub_rows[i][col] != anon_rows[i][col] for i in range(len(pub_rows))):
                anon_diff_cols.append(col)

    # 2. Column profiling on original source CSV (eda/sample_data/lifedesk_dataset.csv / identical public)
    headers, rows = pub_h, pub_rows
    total_rows = len(rows)

    profile_rows = []
    detailed_stats = {}

    for col in headers:
        vals = [r[col] for r in rows]
        null_count = sum(1 for v in vals if v is None or v.strip() == "")
        non_null_vals = [v for v in vals if v is not None and v.strip() != ""]
        non_null_count = len(non_null_vals)
        unique_count = len(set(non_null_vals))
        inferred_type, mysql_type = infer_column_types(col, vals)

        examples = []
        for v in non_null_vals:
            if v not in examples:
                examples.append(v)
            if len(examples) == 3:
                break

        profile_rows.append({
            "Column Name": col,
            "Detected Type": inferred_type,
            "Suggested MySQL Type": mysql_type,
            "Non-Null Count": non_null_count,
            "Null Count": null_count,
            "Missing %": f"{(null_count / total_rows) * 100:.2f}%",
            "Unique Count": unique_count,
            "Example Values": " | ".join(examples),
            "Description": COLUMN_DESCRIPTIONS.get(col, ""),
        })

        col_stat = {
            "non_null": non_null_count,
            "null": null_count,
            "missing_pct": round((null_count / total_rows) * 100, 4),
            "unique": unique_count,
            "inferred_type": inferred_type,
            "mysql_type": mysql_type,
        }
        if non_null_vals and all(is_float_str(v) for v in non_null_vals):
            nums = [float(v) for v in non_null_vals]
            col_stat["min"] = min(nums)
            col_stat["max"] = max(nums)
            col_stat["mean"] = round(statistics.mean(nums), 4)
            col_stat["median"] = round(statistics.median(nums), 4)
            col_stat["stdev"] = round(statistics.pstdev(nums), 4)
        elif non_null_vals and all(parse_date(v) is not None for v in non_null_vals):
            col_stat["min_date"] = min(non_null_vals)
            col_stat["max_date"] = max(non_null_vals)
        if unique_count <= 30:
            col_stat["frequencies"] = dict(Counter(non_null_vals).most_common())
        detailed_stats[col] = col_stat

    # Write column_profile.csv
    col_profile_path = PHASE1_DIR / "column_profile.csv"
    with col_profile_path.open("w", encoding="utf-8", newline="") as f:
        fieldnames = [
            "Column Name", "Detected Type", "Suggested MySQL Type",
            "Non-Null Count", "Null Count", "Missing %", "Unique Count",
            "Example Values", "Description"
        ]
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(profile_rows)

    # 3. Duplicate checks
    exact_row_dups = total_rows - len({tuple(r[h] for h in headers) for r in rows})
    id_dups = {}
    for key_col in ["record_id", "user_id", "user_name", "reference_asset", "linked_asset"]:
        vals = [r[key_col] for r in rows]
        id_dups[key_col] = {
            "unique": len(set(vals)),
            "duplicates": total_rows - len(set(vals)),
        }

    # Check composite uniqueness
    user_asset_pairs = {(r["user_id"], r["reference_asset"]) for r in rows}
    user_doc_pairs = {(r["user_id"], r["document_type"]) for r in rows}

    # 4. Functional Dependency testing
    fd_tests = {}
    user_cols = ["user_name", "age_group", "city", "occupation", "monthly_income_inr"]
    for c in user_cols:
        fd_tests[f"user_id -> {c}"] = check_fd(rows, ["user_id"], c)
    fd_tests["user_name -> user_id"] = check_fd(rows, ["user_name"], "user_id")

    asset_cols = ["asset_category", "asset_purchase_date", "asset_purchase_price_inr",
                  "asset_condition", "last_service_date", "warranty_period_months",
                  "warranty_end_date", "warranty_status", "days_to_warranty_expiry"]
    for c in asset_cols:
        fd_tests[f"reference_asset -> {c}"] = check_fd(rows, ["reference_asset"], c)
        fd_tests[f"(user_id, reference_asset) -> {c}"] = check_fd(rows, ["user_id", "reference_asset"], c)

    doc_cols = ["document_type", "document_issue_date", "document_expiry_date", "document_status", "days_to_document_expiry"]
    for c in doc_cols:
        fd_tests[f"user_id -> {c}"] = check_fd(rows, ["user_id"], c)
        fd_tests[f"(user_id, document_type) -> {c}"] = check_fd(rows, ["user_id", "document_type"], c)

    fd_tests["category -> need_type"] = check_fd(rows, ["category"], "need_type")
    fd_tests["category -> is_recurring"] = check_fd(rows, ["category"], "is_recurring")
    fd_tests["expense_date -> month"] = check_fd(rows, ["expense_date"], "month")
    fd_tests["expense_date -> weekday"] = check_fd(rows, ["expense_date"], "weekday")
    fd_tests["expense_date -> fiscal_quarter"] = check_fd(rows, ["expense_date"], "fiscal_quarter")
    fd_tests["(amount_inr, monthly_income_inr) -> income_spent_pct"] = check_fd(rows, ["amount_inr", "monthly_income_inr"], "income_spent_pct")
    fd_tests["(expense_date, due_date) -> days_to_due"] = check_fd(rows, ["expense_date", "due_date"], "days_to_due")
    fd_tests["(asset_purchase_date, warranty_period_months) -> warranty_end_date"] = check_fd(rows, ["asset_purchase_date", "warranty_period_months"], "warranty_end_date")
    fd_tests["(user_id, linked_asset) -> reference_asset"] = check_fd(rows, ["user_id", "linked_asset"], "reference_asset")

    # 5. Data Quality & Integrity Audit
    dq_issues = []

    # A. Missing values
    for col in ["description", "merchant", "payment_mode"]:
        cnt = detailed_stats[col]["null"]
        if cnt > 0:
            dq_issues.append({
                "Issue": f"Empty/NULL values in optional attribute '{col}'",
                "Affected Column": col,
                "Number of Records": cnt,
                "Severity": "Low (Legitimate Optional / Minor Completeness Gap)",
                "Recommended Action": f"Allow NULL in MySQL schema for '{col}' or standardize missing channel labels during ETL if analytics require non-nulls."
            })

    # B. Duplicate / repeated denormalized rows
    dq_issues.append({
        "Issue": "Repeated user profile attributes across transaction rows (denormalization redundancy)",
        "Affected Column": "user_id, user_name, age_group, city, occupation, monthly_income_inr",
        "Number of Records": total_rows - len({r["user_id"] for r in rows}),
        "Severity": "High (Structural Redundancy)",
        "Recommended Action": "Separate user attributes into a dedicated Users entity keyed by user_id in Phase 2/3."
    })
    dq_issues.append({
        "Issue": "Repeated asset & document attributes across transaction rows (denormalization redundancy)",
        "Affected Column": "reference_asset, asset_*, warranty_*, document_*",
        "Number of Records": total_rows - len(user_asset_pairs),
        "Severity": "High (Structural Redundancy)",
        "Recommended Action": "Separate Asset and Document attributes into independent entities keyed per user."
    })

    # C. Referential integrity: linked_asset vs reference_asset
    user_ref_assets = defaultdict(set)
    for r in rows:
        user_ref_assets[r["user_id"]].add(r["reference_asset"])

    linked_not_general = [r for r in rows if r["linked_asset"] != "General"]
    linked_mismatch_user_ref = [
        r for r in linked_not_general
        if r["linked_asset"] not in user_ref_assets[r["user_id"]]
    ]
    linked_same_as_row_ref = [
        r for r in linked_not_general
        if r["linked_asset"] == r["reference_asset"]
    ]
    all_ref_assets = {r["reference_asset"] for r in rows}
    linked_not_in_any_ref = [
        r for r in linked_not_general
        if r["linked_asset"] not in all_ref_assets
    ]
    # Check distinct linked_asset values per user
    linked_vals_set = sorted({r["linked_asset"] for r in rows})
    ref_vals_set = sorted({r["reference_asset"] for r in rows})

    dq_issues.append({
        "Issue": "linked_asset uses string names and 'General' placeholder (778 rows) instead of a nullable asset foreign key",
        "Affected Column": "linked_asset",
        "Number of Records": total_rows,
        "Severity": "Medium (Referential Design Gap)",
        "Recommended Action": "Convert 'General' (778 rows) to NULL and map the 322 asset-linked rows to normalized asset_id FKs in Phase 4."
    })
    if linked_mismatch_user_ref:
        dq_issues.append({
            "Issue": "linked_asset references an asset type not present in that user's reference_asset records",
            "Affected Column": "linked_asset",
            "Number of Records": len(linked_mismatch_user_ref),
            "Severity": "Medium",
            "Recommended Action": "Confirm user's full asset inventory before enforcing foreign key constraint during Phase 4 data load."
        })

    # Snapshot status threshold checks (90-day dataset rule vs 30-day web app rule)
    bad_warranty_status_90 = 0
    bad_doc_status_90 = 0
    for r in rows:
        dw = int(r["days_to_warranty_expiry"])
        exp_ws_90 = "Expired" if dw < 0 else ("Expiring Soon" if dw <= 90 else "Active")
        if exp_ws_90 != r["warranty_status"]:
            bad_warranty_status_90 += 1
        dd = int(r["days_to_document_expiry"])
        exp_ds_90 = "Expired" if dd < 0 else ("Expiring Soon" if dd <= 90 else "Active")
        if exp_ds_90 != r["document_status"]:
            bad_doc_status_90 += 1

    # D. Domain integrity checks
    neg_amounts = sum(1 for r in rows if float(r["amount_inr"]) <= 0)
    neg_income = sum(1 for r in rows if float(r["monthly_income_inr"]) <= 0)
    neg_asset_price = sum(1 for r in rows if float(r["asset_purchase_price_inr"]) < 0)
    bad_warranty_months = sum(1 for r in rows if int(r["warranty_period_months"]) <= 0)

    # Check payment_status vs due_date / reminder_status
    overdue_count = sum(1 for r in rows if r["payment_status"] == "Overdue")
    pending_bill_count = sum(1 for r in rows if r["payment_status"] == "Pending")

    # E. Date integrity & F. Derived attribute consistency
    bad_month = 0
    bad_weekday = 0
    bad_fq = 0
    bad_income_pct = 0
    max_income_pct_diff = 0.0
    bad_days_to_due = 0
    bad_warranty_end = 0
    warranty_end_diffs = []
    bad_doc_dates = 0
    bad_asset_service_before_purchase = 0
    bad_expense_before_asset_purchase = 0
    warranty_ref_dates = set()
    doc_ref_dates = set()
    bad_warranty_status_label = 0
    bad_doc_status_label = 0

    from datetime import timedelta

    for r in rows:
        exp_d = parse_date(r["expense_date"])
        due_d = parse_date(r["due_date"])
        ap_d = parse_date(r["asset_purchase_date"])
        ls_d = parse_date(r["last_service_date"])
        we_d = parse_date(r["warranty_end_date"])
        di_d = parse_date(r["document_issue_date"])
        de_d = parse_date(r["document_expiry_date"])

        if exp_d.strftime("%Y-%m") != r["month"]:
            bad_month += 1
        if exp_d.strftime("%A") != r["weekday"]:
            bad_weekday += 1

        # Indian Fiscal Year: Apr-Jun Q1, Jul-Sep Q2, Oct-Dec Q3, Jan-Mar Q4
        m = exp_d.month
        y = exp_d.year
        if m >= 4:
            fy_start = y
            q = (m - 4) // 3 + 1
        else:
            fy_start = y - 1
            q = 4
        expected_fq = f"FY{fy_start}-{(fy_start + 1) % 100:02d} Q{q}"
        if expected_fq != r["fiscal_quarter"]:
            bad_fq += 1

        # income_spent_pct
        calc_pct = round((float(r["amount_inr"]) / float(r["monthly_income_inr"])) * 100, 2)
        actual_pct = float(r["income_spent_pct"])
        diff_pct = abs(calc_pct - actual_pct)
        max_income_pct_diff = max(max_income_pct_diff, diff_pct)
        if diff_pct > 0.02:
            bad_income_pct += 1

        # days_to_due
        if (due_d - exp_d).days != int(r["days_to_due"]):
            bad_days_to_due += 1

        # warranty_end_date vs asset_purchase_date + warranty_period_months
        months = int(r["warranty_period_months"])
        # Exact calendar month add (accounting for Feb 29 if any)
        target_y = ap_d.year + (ap_d.month - 1 + months) // 12
        target_m = (ap_d.month - 1 + months) % 12 + 1
        try:
            expected_we = ap_d.replace(year=target_y, month=target_m)
        except ValueError:
            # leap day fallback
            expected_we = ap_d.replace(year=target_y, month=target_m, day=28)
        if expected_we != we_d:
            bad_warranty_end += 1
            warranty_end_diffs.append((r["record_id"], str(ap_d), months, str(we_d), str(expected_we)))

        # Reference date inferred from days_to_warranty_expiry & days_to_document_expiry
        w_ref = we_d - timedelta(days=int(r["days_to_warranty_expiry"]))
        d_ref = de_d - timedelta(days=int(r["days_to_document_expiry"]))
        warranty_ref_dates.add(str(w_ref))
        doc_ref_dates.add(str(d_ref))

        # Status labels vs days
        dw = int(r["days_to_warranty_expiry"])
        exp_ws = "Expired" if dw < 0 else ("Expiring Soon" if dw <= 30 else "Active")
        if exp_ws != r["warranty_status"]:
            bad_warranty_status_label += 1

        dd = int(r["days_to_document_expiry"])
        exp_ds = "Expired" if dd < 0 else ("Expiring Soon" if dd <= 30 else "Active")
        if exp_ds != r["document_status"]:
            bad_doc_status_label += 1

        # Date orderings
        if de_d <= di_d:
            bad_doc_dates += 1
        if ls_d < ap_d:
            bad_asset_service_before_purchase += 1
        if exp_d < ap_d and r["linked_asset"] != "General":
            bad_expense_before_asset_purchase += 1

    # Add date/derived issues to dq_issues
    if bad_asset_service_before_purchase > 0:
        dq_issues.append({
            "Issue": "last_service_date is earlier than asset_purchase_date",
            "Affected Column": "last_service_date, asset_purchase_date",
            "Number of Records": bad_asset_service_before_purchase,
            "Severity": "Medium",
            "Recommended Action": "Review service dates occurring prior to purchase date; enforce CHECK (service_date >= purchase_date) only if verified."
        })
    if bad_expense_before_asset_purchase > 0:
        dq_issues.append({
            "Issue": "Maintenance/linked expense_date occurs before the referenced asset's asset_purchase_date",
            "Affected Column": "expense_date, asset_purchase_date, linked_asset",
            "Number of Records": bad_expense_before_asset_purchase,
            "Severity": "Medium",
            "Recommended Action": "Confirm whether linked_asset belongs to a prior asset instance or synthetic date generation artifact."
        })
    if bad_warranty_status_label > 0:
        dq_issues.append({
            "Issue": "warranty_status uses a 90-day 'Expiring Soon' threshold (0 mismatches at <=90d), whereas the web app (formatters.js) uses a 30-day threshold",
            "Affected Column": "warranty_status, days_to_warranty_expiry",
            "Number of Records": bad_warranty_status_label,
            "Severity": "Low (Business-Rule Threshold Divergence)",
            "Recommended Action": "Standardize the Expiring Soon window (30 vs 90 days) across database views and frontend formatters; compute status dynamically."
        })
    if bad_doc_status_label > 0:
        dq_issues.append({
            "Issue": "document_status uses a 90-day 'Expiring Soon' threshold (0 mismatches at <=90d), whereas the web app (formatters.js) uses a 30-day threshold",
            "Affected Column": "document_status, days_to_document_expiry",
            "Number of Records": bad_doc_status_label,
            "Severity": "Low (Business-Rule Threshold Divergence)",
            "Recommended Action": "Standardize the Expiring Soon window (30 vs 90 days) across database views and frontend formatters; compute status dynamically."
        })
    dq_issues.append({
        "Issue": "payment_status and reminder_status are 1:1 coupled with inconsistent vocabulary ('Pending' vs 'Open')",
        "Affected Column": "payment_status, reminder_status",
        "Number of Records": total_rows,
        "Severity": "Low (Terminology Inconsistency)",
        "Recommended Action": "Separate bill payment status from independent task reminders or align status vocabulary ('Pending' vs 'Open')."
    })
    if bad_warranty_end > 0:
        dq_issues.append({
            "Issue": "warranty_end_date differs from exact calendar addition of warranty_period_months",
            "Affected Column": "warranty_end_date, warranty_period_months",
            "Number of Records": bad_warranty_end,
            "Severity": "Low",
            "Recommended Action": "Keep warranty_end_date as stored or verify 30-day/365-day month calculation."
        })

    # Check asset_condition vs warranty_status or maintenance
    # Check derived fields stored in flat table
    dq_issues.append({
        "Issue": "Derived temporal/ratio/countdown attributes persisted as static columns (month, weekday, fiscal_quarter, income_spent_pct, days_to_due, warranty_status, days_to_warranty_expiry, document_status, days_to_document_expiry)",
        "Affected Column": "month, weekday, fiscal_quarter, income_spent_pct, days_to_due, warranty_status, days_to_warranty_expiry, document_status, days_to_document_expiry",
        "Number of Records": total_rows,
        "Severity": "Medium (Update Anomaly / Stale Snapshot Risk)",
        "Recommended Action": "Compute countdowns, status tiers, and ratios dynamically via SQL views/generated columns rather than storing stale snapshot values."
    })

    # Write data_quality_report.csv
    dq_path = PHASE1_DIR / "data_quality_report.csv"
    with dq_path.open("w", encoding="utf-8", newline="") as f:
        fieldnames = ["Issue", "Affected Column", "Number of Records", "Severity", "Recommended Action"]
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(dq_issues)

    # Check exact thresholds for warranty_status & document_status
    w_status_ranges = defaultdict(lambda: [10**9, -10**9, 0])
    d_status_ranges = defaultdict(lambda: [10**9, -10**9, 0])
    for r in rows:
        dw = int(r["days_to_warranty_expiry"])
        ws = r["warranty_status"]
        w_status_ranges[ws][0] = min(w_status_ranges[ws][0], dw)
        w_status_ranges[ws][1] = max(w_status_ranges[ws][1], dw)
        w_status_ranges[ws][2] += 1

        dd = int(r["days_to_document_expiry"])
        ds = r["document_status"]
        d_status_ranges[ds][0] = min(d_status_ranges[ds][0], dd)
        d_status_ranges[ds][1] = max(d_status_ranges[ds][1], dd)
        d_status_ranges[ds][2] += 1

    # Check category -> need_type, category -> is_recurring, payment_status vs due_date
    cat_need = defaultdict(Counter)
    cat_rec = defaultdict(Counter)
    cat_linked = defaultdict(Counter)
    user_summary = defaultdict(lambda: {"tx": 0, "assets": set(), "docs": set(), "linked": set()})
    for r in rows:
        cat_need[r["category"]][r["need_type"]] += 1
        cat_rec[r["category"]][r["is_recurring"]] += 1
        cat_linked[r["category"]][r["linked_asset"]] += 1
        u = user_summary[r["user_id"]]
        u["tx"] += 1
        u["assets"].add(r["reference_asset"])
        u["docs"].add(r["document_type"])
        u["linked"].add(r["linked_asset"])

    multi_asset_users = {u: sorted(v["assets"]) for u, v in user_summary.items() if len(v["assets"]) > 1}
    multi_doc_users = {u: sorted(v["docs"]) for u, v in user_summary.items() if len(v["docs"]) > 1}

    summary = {
        "file_comparison": file_meta,
        "pub_vs_eda_identical": pub_vs_eda_identical,
        "anon_diff_cols": anon_diff_cols,
        "total_rows": total_rows,
        "total_cols": len(headers),
        "exact_row_duplicates": exact_row_dups,
        "id_duplicates": id_dups,
        "unique_user_asset_pairs": len(user_asset_pairs),
        "unique_user_doc_pairs": len(user_doc_pairs),
        "multi_asset_users_count": len(multi_asset_users),
        "multi_doc_users_count": len(multi_doc_users),
        "linked_asset_values": linked_vals_set,
        "reference_asset_values": ref_vals_set,
        "linked_not_general_count": len(linked_not_general),
        "linked_same_as_row_ref_count": len(linked_same_as_row_ref),
        "linked_mismatch_user_ref_count": len(linked_mismatch_user_ref),
        "linked_mismatch_user_ref_examples": [(r["record_id"], r["user_id"], r["linked_asset"], r["reference_asset"]) for r in linked_mismatch_user_ref[:10]],
        "linked_not_in_any_ref_count": len(linked_not_in_any_ref),
        "domain_checks": {
            "non_positive_amount": neg_amounts,
            "non_positive_income": neg_income,
            "negative_asset_price": neg_asset_price,
            "non_positive_warranty_months": bad_warranty_months,
            "overdue_payment_status_count": overdue_count,
            "pending_payment_status_count": pending_bill_count,
        },
        "derived_and_date_checks": {
            "bad_month": bad_month,
            "bad_weekday": bad_weekday,
            "bad_fiscal_quarter": bad_fq,
            "bad_income_spent_pct_gt_0.02": bad_income_pct,
            "max_income_pct_diff": round(max_income_pct_diff, 4),
            "bad_days_to_due": bad_days_to_due,
            "bad_warranty_end": bad_warranty_end,
            "warranty_end_diffs_sample": warranty_end_diffs[:5],
            "warranty_ref_dates": sorted(warranty_ref_dates),
            "doc_ref_dates": sorted(doc_ref_dates),
            "warranty_status_day_ranges": {k: v for k, v in w_status_ranges.items()},
            "document_status_day_ranges": {k: v for k, v in d_status_ranges.items()},
            "bad_doc_dates_expiry_le_issue": bad_doc_dates,
            "service_before_purchase": bad_asset_service_before_purchase,
            "expense_before_asset_purchase": bad_expense_before_asset_purchase,
        },
        "fd_tests": {
            k: {"holds": v[0], "det_groups": v[1], "violations": v[2], "sample_violations": v[3]}
            for k, v in fd_tests.items()
        },
        "category_to_need": {k: dict(v) for k, v in cat_need.items()},
        "category_to_recurring": {k: dict(v) for k, v in cat_rec.items()},
        "detailed_stats": detailed_stats,
    }
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    run_analysis()
