"""
build_excel_workbook.py
=======================
Builds  excel/Olist_Initial_Analysis.xlsx  from the cleaned tables in data/processed/.

Run order:  notebook 02 (creates data/processed/*.csv)  ->  python excel/build_excel_workbook.py

What the workbook contains
--------------------------
  README            purpose, metric definitions, how sheets connect
  KPI_Dashboard     KPI cards (live Excel formulas) + 4 native Excel charts
  Monthly_Trend     monthly orders / revenue / AOV / MoM growth / running total (SUMIFS, COUNTIFS formulas)
  Category_Summary  top-15 categories: revenue, units, share % (formulas)
  State_Summary     states: orders, revenue, share %, late % (formulas)
  Payment_Summary   payment type summary (formulas over the payments sheet)
  Data_Quality      duplicates / missing values / quality checks (values copied from notebook 01 profile files)
  PivotTable_Guide  click-by-click steps to build the PivotTables and PivotCharts on the data sheets
  Data_Orders       one row per order (cleaned)          <- source for formulas / PivotTables
  Data_Items        one row per order item (cleaned)
  Data_Payments     one row per payment part (cleaned)
  Data_Customers    one row per real customer (valid orders)

HONEST LIMITATION: Python libraries cannot create real PivotTable objects. This script therefore builds
formula-driven summary tables ("pivot-style") with native charts, plus an exact step-by-step guide for
creating true PivotTables/PivotCharts in Excel in about 5 minutes.

Metric definitions are identical to the SQL views, the notebooks and the Power BI DAX measures.
"""
from pathlib import Path
import sys

import pandas as pd
import xlsxwriter

ROOT = Path(__file__).resolve().parent.parent
PROC = ROOT / "data" / "processed"
REPORTS = ROOT / "reports"
OUT = ROOT / "excel" / "Olist_Initial_Analysis.xlsx"

need = ["fact_orders", "fact_order_items", "fact_payments", "customer_summary"]
absent = [n for n in need if not (PROC / f"{n}.csv").exists()]
if absent:
    sys.exit(f"Missing processed files {absent}. Run notebook 02_data_cleaning first.")

# ---------------------------------------------------------------- load
orders = pd.read_csv(PROC / "fact_orders.csv", parse_dates=["purchase_date", "purchase_month_start"])
items = pd.read_csv(PROC / "fact_order_items.csv")
pay = pd.read_csv(PROC / "fact_payments.csv")
cust = pd.read_csv(PROC / "customer_summary.csv")

ORDER_COLS = ["order_id", "customer_unique_id", "customer_state", "order_status", "purchase_date", "purchase_month_start",
              "is_valid_order", "items_count", "revenue", "freight", "avg_review_score", "is_delivered", "is_late",
              "delivery_days", "delay_days", "primary_payment_type", "customer_order_seq"]
ITEM_COLS = ["order_id", "order_item_id", "product_id", "category", "customer_state", "is_valid_order", "price", "freight_value"]
PAY_COLS = ["order_id", "payment_type", "payment_installments", "payment_value"]
CUST_COLS = ["customer_unique_id", "orders", "revenue", "segment", "is_repeat_customer"]

orders = orders[ORDER_COLS].copy()
items = items[ITEM_COLS].copy()
# keep payments of valid orders only so formulas need no extra filter
valid_ids = set(orders.loc[orders.is_valid_order == 1, "order_id"])
pay = pay[PAY_COLS][pay.order_id.isin(valid_ids)].copy()
cust = cust[CUST_COLS].copy()

# ---------------------------------------------------------------- workbook + formats
wb = xlsxwriter.Workbook(OUT, {"nan_inf_to_errors": False, "default_date_format": "yyyy-mm-dd"})
NAVY, ORANGE, LIGHT = "#1F4E79", "#F28E2B", "#DCE6F1"
f_title = wb.add_format({"bold": True, "font_size": 18, "font_color": NAVY})
f_sub = wb.add_format({"italic": True, "font_color": "#595959"})
f_head = wb.add_format({"bold": True, "bg_color": NAVY, "font_color": "white", "border": 1, "align": "center", "valign": "vcenter", "text_wrap": True})
f_txt = wb.add_format({"border": 1})
f_int = wb.add_format({"border": 1, "num_format": "#,##0"})
f_money = wb.add_format({"border": 1, "num_format": '"R$" #,##0.00'})
f_pct = wb.add_format({"border": 1, "num_format": "0.00%"})
f_date = wb.add_format({"border": 1, "num_format": "mmm yyyy"})
f_dec = wb.add_format({"border": 1, "num_format": "0.00"})
f_wrap = wb.add_format({"text_wrap": True, "valign": "top"})
f_bold = wb.add_format({"bold": True})
f_kpi_lab = wb.add_format({"bold": True, "font_color": "white", "bg_color": NAVY, "align": "center", "valign": "vcenter", "font_size": 11, "text_wrap": True, "border": 1})
kpi_fmt = lambda nf: wb.add_format({"bold": True, "font_size": 20, "font_color": NAVY, "bg_color": LIGHT, "align": "center", "valign": "vcenter", "num_format": nf, "border": 1})
d_date = wb.add_format({"num_format": "yyyy-mm-dd"})
d_month = wb.add_format({"num_format": "mmm yyyy"})
d_money = wb.add_format({"num_format": "#,##0.00"})

# Sheet creation order = tab order
ws_readme = wb.add_worksheet("README")
ws_kpi = wb.add_worksheet("KPI_Dashboard")
ws_m = wb.add_worksheet("Monthly_Trend")
ws_c = wb.add_worksheet("Category_Summary")
ws_s = wb.add_worksheet("State_Summary")
ws_p = wb.add_worksheet("Payment_Summary")
ws_q = wb.add_worksheet("Data_Quality")
ws_g = wb.add_worksheet("PivotTable_Guide")
ws_o = wb.add_worksheet("Data_Orders")
ws_i = wb.add_worksheet("Data_Items")
ws_pay = wb.add_worksheet("Data_Payments")
ws_cu = wb.add_worksheet("Data_Customers")


def write_data_sheet(ws, df, date_cols=(), month_cols=(), money_cols=()):
    """Write a DataFrame as an Excel Table (filter buttons, banding). Blank for missing values."""
    n = len(df)
    for j, c in enumerate(df.columns):
        fmt = d_date if c in date_cols else d_month if c in month_cols else d_money if c in money_cols else None
        for i, v in enumerate(df[c].tolist(), start=1):
            if pd.isna(v):
                continue
            if c in date_cols or c in month_cols:
                ws.write_datetime(i, j, v.to_pydatetime(), fmt)
            elif isinstance(v, str):
                ws.write_string(i, j, v)
            else:
                ws.write_number(i, j, float(v), fmt)
    ws.add_table(0, 0, n, len(df.columns) - 1, {"columns": [{"header": c} for c in df.columns], "style": "Table Style Light 9", "name": "tbl_" + ws.get_name()[5:]})
    ws.freeze_panes(1, 0)
    ws.set_column(0, len(df.columns) - 1, 16)
    return n


n_o = write_data_sheet(ws_o, orders, date_cols=["purchase_date"], month_cols=["purchase_month_start"], money_cols=["revenue", "freight"])
n_i = write_data_sheet(ws_i, items, money_cols=["price", "freight_value"])
n_p = write_data_sheet(ws_pay, pay, money_cols=["payment_value"])
n_c = write_data_sheet(ws_cu, cust, money_cols=["revenue"])


def rng(sheet, df, col, n):
    """Absolute range for a column of a data sheet, e.g. Data_Orders!$I$2:$I$100001"""
    letter = xlsxwriter.utility.xl_col_to_name(list(df.columns).index(col))
    return f"{sheet}!${letter}$2:${letter}${n + 1}"


O = {c: rng("Data_Orders", orders, c, n_o) for c in orders.columns}
I = {c: rng("Data_Items", items, c, n_i) for c in items.columns}
P = {c: rng("Data_Payments", pay, c, n_p) for c in pay.columns}
C = {c: rng("Data_Customers", cust, c, n_c) for c in cust.columns}

# ---------------------------------------------------------------- Monthly_Trend (formulas)
months = sorted(orders.loc[orders.is_valid_order == 1, "purchase_month_start"].dropna().unique())
ws_m.write(0, 0, "Monthly sales trend (valid orders)", f_title)
ws_m.write(1, 0, "All numbers are live formulas over Data_Orders. Months with very few orders are partial months - interpret growth with care.", f_sub)
hdr = ["Month", "Orders", "Revenue (R$)", "AOV (R$)", "MoM growth %", "Running revenue (R$)", "Late delivery %", "Avg review score"]
for j, h in enumerate(hdr):
    ws_m.write(3, j, h, f_head)
r0 = 4
for k, m in enumerate(months):
    r = r0 + k
    xr = r + 1  # excel row number
    ws_m.write_datetime(r, 0, pd.Timestamp(m).to_pydatetime(), f_date)
    ws_m.write_formula(r, 1, f'=COUNTIFS({O["purchase_month_start"]},$A{xr},{O["is_valid_order"]},1)', f_int)
    ws_m.write_formula(r, 2, f'=SUMIFS({O["revenue"]},{O["purchase_month_start"]},$A{xr},{O["is_valid_order"]},1)', f_money)
    ws_m.write_formula(r, 3, f"=IF(B{xr}=0,0,C{xr}/B{xr})", f_money)
    ws_m.write_formula(r, 4, "=\"\"" if k == 0 else f"=IF(C{xr - 1}=0,\"\",C{xr}/C{xr - 1}-1)", f_pct)
    ws_m.write_formula(r, 5, f"=SUM(C${r0 + 1}:C{xr})", f_money)
    late = f'COUNTIFS({O["purchase_month_start"]},$A{xr},{O["is_valid_order"]},1,{O["is_late"]},1)'
    ontime = f'COUNTIFS({O["purchase_month_start"]},$A{xr},{O["is_valid_order"]},1,{O["is_late"]},0)'
    ws_m.write_formula(r, 6, f"=IF({late}+{ontime}=0,\"\",{late}/({late}+{ontime}))", f_pct)
    ws_m.write_formula(r, 7, f'=IFERROR(AVERAGEIFS({O["avg_review_score"]},{O["purchase_month_start"]},$A{xr},{O["is_valid_order"]},1),"")', f_dec)
last_m = r0 + len(months)
ws_m.set_column(0, 0, 12); ws_m.set_column(1, 7, 18)
ws_m.freeze_panes(4, 1)

# ---------------------------------------------------------------- Category_Summary
cat_rank = items[items.is_valid_order == 1].groupby("category").price.sum().sort_values(ascending=False)
top_cats = cat_rank.head(15).index.tolist()
ws_c.write(0, 0, "Top 15 categories by revenue (valid orders)", f_title)
ws_c.write(1, 0, "Category list ranked in Python; every number is a live formula over Data_Items.", f_sub)
for j, h in enumerate(["Category", "Revenue (R$)", "Units sold", "Avg price (R$)", "Share of total revenue"]):
    ws_c.write(3, j, h, f_head)
total_rev_f = f'SUMIFS({I["price"]},{I["is_valid_order"]},1)'
for k, c in enumerate(top_cats):
    r, xr = 4 + k, 5 + k
    ws_c.write_string(r, 0, c, f_txt)
    ws_c.write_formula(r, 1, f'=SUMIFS({I["price"]},{I["category"]},$A{xr},{I["is_valid_order"]},1)', f_money)
    ws_c.write_formula(r, 2, f'=COUNTIFS({I["category"]},$A{xr},{I["is_valid_order"]},1)', f_int)
    ws_c.write_formula(r, 3, f"=IF(C{xr}=0,0,B{xr}/C{xr})", f_money)
    ws_c.write_formula(r, 4, f"=B{xr}/{total_rev_f}", f_pct)
ws_c.set_column(0, 0, 32); ws_c.set_column(1, 4, 20)
last_c = 4 + len(top_cats)

# ---------------------------------------------------------------- State_Summary
states = orders[orders.is_valid_order == 1].groupby("customer_state").revenue.sum().sort_values(ascending=False).index.tolist()
ws_s.write(0, 0, "Sales by customer state (valid orders)", f_title)
ws_s.write(1, 0, "State list ranked by revenue in Python; numbers are live formulas over Data_Orders.", f_sub)
for j, h in enumerate(["State", "Orders", "Revenue (R$)", "Share of revenue", "AOV (R$)", "Late delivery %"]):
    ws_s.write(3, j, h, f_head)
for k, s in enumerate(states):
    r, xr = 4 + k, 5 + k
    ws_s.write_string(r, 0, s, f_txt)
    ws_s.write_formula(r, 1, f'=COUNTIFS({O["customer_state"]},$A{xr},{O["is_valid_order"]},1)', f_int)
    ws_s.write_formula(r, 2, f'=SUMIFS({O["revenue"]},{O["customer_state"]},$A{xr},{O["is_valid_order"]},1)', f_money)
    ws_s.write_formula(r, 3, f'=C{xr}/SUMIFS({O["revenue"]},{O["is_valid_order"]},1)', f_pct)
    ws_s.write_formula(r, 4, f"=IF(B{xr}=0,0,C{xr}/B{xr})", f_money)
    late = f'COUNTIFS({O["customer_state"]},$A{xr},{O["is_valid_order"]},1,{O["is_late"]},1)'
    ont = f'COUNTIFS({O["customer_state"]},$A{xr},{O["is_valid_order"]},1,{O["is_late"]},0)'
    ws_s.write_formula(r, 5, f"=IF({late}+{ont}=0,\"\",{late}/({late}+{ont}))", f_pct)
ws_s.set_column(0, 0, 10); ws_s.set_column(1, 5, 18)
last_s = 4 + len(states)

# ---------------------------------------------------------------- Payment_Summary
ptypes = pay.groupby("payment_type").payment_value.sum().sort_values(ascending=False).index.tolist()
ws_p.write(0, 0, "Payment methods (valid orders)", f_title)
ws_p.write(1, 0, "Payments sheet contains payments of valid orders only. One order can have several payment rows.", f_sub)
for j, h in enumerate(["Payment type", "Payment rows", "Payment value (R$)", "Share of value", "Avg payment (R$)"]):
    ws_p.write(3, j, h, f_head)
for k, t in enumerate(ptypes):
    r, xr = 4 + k, 5 + k
    ws_p.write_string(r, 0, t, f_txt)
    ws_p.write_formula(r, 1, f'=COUNTIFS({P["payment_type"]},$A{xr})', f_int)
    ws_p.write_formula(r, 2, f'=SUMIFS({P["payment_value"]},{P["payment_type"]},$A{xr})', f_money)
    ws_p.write_formula(r, 3, f'=C{xr}/SUM({P["payment_value"]})', f_pct)
    ws_p.write_formula(r, 4, f"=IF(B{xr}=0,0,C{xr}/B{xr})", f_money)
ws_p.set_column(0, 0, 18); ws_p.set_column(1, 4, 20)
last_p = 4 + len(ptypes)

# ---------------------------------------------------------------- KPI_Dashboard
ws_kpi.hide_gridlines(2)
ws_kpi.set_column(0, 12, 17)
ws_kpi.merge_range("A1:L1", "E-Commerce Sales & Customer Behavior - Executive Summary (Excel)", f_title)
ws_kpi.merge_range("A2:L2", "KPI cards are live formulas over the Data_* sheets (valid orders only; revenue = item price, freight excluded).", f_sub)
cards = [
    ("Total Orders", f'=COUNTIFS({O["is_valid_order"]},1)', "#,##0"),
    ("Total Revenue (R$)", f'=SUMIFS({O["revenue"]},{O["is_valid_order"]},1)', '"R$" #,##0'),
    ("Average Order Value (R$)", "=C5/A5", '"R$" #,##0.00'),   # revenue card (C5) / orders card (A5)
    ("Unique Customers", f"=ROWS({C['customer_unique_id']})", "#,##0"),
    ("Average Review Score", f'=AVERAGEIFS({O["avg_review_score"]},{O["is_valid_order"]},1)', "0.00"),
    ("Late Delivery Rate", f'=COUNTIFS({O["is_valid_order"]},1,{O["is_late"]},1)/(COUNTIFS({O["is_valid_order"]},1,{O["is_late"]},1)+COUNTIFS({O["is_valid_order"]},1,{O["is_late"]},0))', "0.00%"),
]
for k, (lab, fml, nf) in enumerate(cards):
    c0 = k * 2
    ws_kpi.merge_range(3, c0, 3, c0 + 1, lab, f_kpi_lab)
    ws_kpi.merge_range(4, c0, 5, c0 + 1, "", kpi_fmt(nf))
    ws_kpi.write_formula(4, c0, fml, kpi_fmt(nf))

# second KPI row
cards2 = [
    ("Repeat Customer Rate", f'=COUNTIF({C["orders"]},">1")/ROWS({C["orders"]})', "0.00%"),
    ("Avg Delivery Time (days)", f'=AVERAGEIFS({O["delivery_days"]},{O["is_valid_order"]},1,{O["is_late"]},">=0")', "0.0"),
    ("Cancelled Orders", f'=COUNTIFS({O["order_status"]},"canceled")', "#,##0"),
    ("Total Freight (R$)", f'=SUMIFS({O["freight"]},{O["is_valid_order"]},1)', '"R$" #,##0'),
    ("Items Sold", f'=COUNTIFS({I["is_valid_order"]},1)', "#,##0"),
    ("Orders (all statuses)", f"=ROWS({O['order_id']})", "#,##0"),
]
for k, (lab, fml, nf) in enumerate(cards2):
    c0 = k * 2
    ws_kpi.merge_range(7, c0, 7, c0 + 1, lab, f_kpi_lab)
    ws_kpi.merge_range(8, c0, 9, c0 + 1, "", kpi_fmt(nf))
    ws_kpi.write_formula(8, c0, fml, kpi_fmt(nf))

# --- charts (native Excel charts referencing the summary sheets)
ch1 = wb.add_chart({"type": "column"})
ch1.add_series({"name": "Revenue", "categories": ["Monthly_Trend", r0, 0, last_m - 1, 0], "values": ["Monthly_Trend", r0, 2, last_m - 1, 2], "fill": {"color": NAVY}})
ln = wb.add_chart({"type": "line"})
ln.add_series({"name": "Orders", "categories": ["Monthly_Trend", r0, 0, last_m - 1, 0], "values": ["Monthly_Trend", r0, 1, last_m - 1, 1], "y2_axis": True, "line": {"color": ORANGE, "width": 2.25}})
ch1.combine(ln)
ch1.set_title({"name": "Monthly revenue and orders"}); ch1.set_x_axis({"date_axis": True, "num_format": "mmm yy", "major_unit": 2, "major_unit_type": "months"})
ch1.set_y_axis({"name": "Revenue (R$)", "num_format": "#,##0", "major_gridlines": {"visible": True, "line": {"color": "#E0E0E0"}}}); ln.set_y2_axis({"name": "Orders"})
ch1.set_legend({"position": "bottom"}); ch1.set_size({"width": 720, "height": 330})
ws_kpi.insert_chart("A12", ch1)

ch2 = wb.add_chart({"type": "bar"})
ch2.add_series({"name": "Revenue", "categories": ["Category_Summary", 4, 0, min(last_c, 13) - 0, 0], "values": ["Category_Summary", 4, 1, min(last_c, 13) - 0, 1], "fill": {"color": NAVY}})
ch2.set_title({"name": "Top 10 categories by revenue"}); ch2.set_y_axis({"reverse": True}); ch2.set_x_axis({"num_format": "#,##0"})
ch2.set_legend({"none": True}); ch2.set_size({"width": 560, "height": 330})
ws_kpi.insert_chart("H12", ch2)

ch3 = wb.add_chart({"type": "column"})
ch3.add_series({"name": "Revenue", "categories": ["State_Summary", 4, 0, min(last_s, 13) - 0, 0], "values": ["State_Summary", 4, 2, min(last_s, 13) - 0, 2], "fill": {"color": ORANGE}})
ch3.set_title({"name": "Top 10 states by revenue"}); ch3.set_y_axis({"num_format": "#,##0"}); ch3.set_legend({"none": True}); ch3.set_size({"width": 720, "height": 330})
ws_kpi.insert_chart("A29", ch3)

ch4 = wb.add_chart({"type": "pie"})
ch4.add_series({"name": "Payment value", "categories": ["Payment_Summary", 4, 0, last_p - 1, 0], "values": ["Payment_Summary", 4, 2, last_p - 1, 2],
                "data_labels": {"percentage": True, "leader_lines": True}})
ch4.set_title({"name": "Payment value by method"}); ch4.set_size({"width": 560, "height": 330})
ws_kpi.insert_chart("H29", ch4)

# ---------------------------------------------------------------- Data_Quality (values from notebook 01 profile files)
ws_q.write(0, 0, "Data quality summary", f_title)
ws_q.write(1, 0, "Values below were computed by notebook 01_data_understanding on the RAW files and copied here (not recalculated in Excel).", f_sub)
row = 3
blocks = [("Rows and columns per raw dataset", "profile_shapes.csv"), ("Duplicates (exact rows and repeated keys)", "profile_duplicates.csv"),
          ("Missing values", "profile_missing_values.csv"), ("Foreign-key orphan checks", "profile_foreign_keys.csv"),
          ("Other quality checks", "profile_quality_checks.csv"), ("Relationship gaps", "profile_relationship_gaps.csv"),
          ("Cleaning decisions log (notebook 02)", "cleaning_log.csv")]
for title, fname in blocks:
    ws_q.write(row, 0, title, wb.add_format({"bold": True, "font_size": 12, "font_color": NAVY}))
    row += 1
    p = REPORTS / fname
    if not p.exists():
        ws_q.write(row, 0, f"{fname} not found - run notebooks 01 and 02 first.", f_sub)
        row += 2
        continue
    df = pd.read_csv(p)
    for j, c in enumerate(df.columns):
        ws_q.write(row, j, c, f_head)
    for i, rec in enumerate(df.itertuples(index=False), start=1):
        for j, v in enumerate(rec):
            if pd.isna(v):
                ws_q.write_blank(row + i, j, None, f_txt)
            elif isinstance(v, str):
                ws_q.write_string(row + i, j, v, f_txt)
            else:
                ws_q.write_number(row + i, j, float(v), f_txt)
    row += len(df) + 3
ws_q.set_column(0, 0, 34); ws_q.set_column(1, 8, 22)

# ---------------------------------------------------------------- PivotTable_Guide
steps = [
    ("PIVOT 1 - Monthly revenue and orders", [
        "Open sheet Data_Orders and click any cell inside the table.",
        "Insert > PivotTable > From Table/Range > New Worksheet. Name the sheet Pivot_Monthly.",
        "Drag purchase_month_start to ROWS (right-click a date > Group > Months and Years if Excel splits it).",
        "Drag is_valid_order to FILTERS and select 1 (valid orders only).",
        "Drag order_id to VALUES (set to Count) and revenue to VALUES (Sum). Format revenue as currency.",
        "In VALUES, add revenue again > Show Values As > '% Difference From' > Base field Month > Base item (previous) = month-over-month growth.",
        "PivotTable Analyze > PivotChart > Combo: revenue as clustered column, order count as line on the secondary axis.",
    ]),
    ("PIVOT 2 - Revenue by category (Data_Items)", [
        "Click inside the Data_Items table > Insert > PivotTable > New Worksheet (Pivot_Category).",
        "category to ROWS, is_valid_order to FILTERS (select 1), price to VALUES (Sum).",
        "Right-click a revenue value > Show Values As > '% of Grand Total' to get revenue contribution.",
        "Sort descending (right-click > Sort > Largest to Smallest) and Value Filters > Top 10.",
        "Insert a PivotChart > Bar chart.",
    ]),
    ("PIVOT 3 - State performance", [
        "Data_Orders > Insert PivotTable (Pivot_State). customer_state to ROWS; is_valid_order to FILTERS = 1.",
        "VALUES: order_id (Count), revenue (Sum), is_late (Average) -> average of a 0/1 column = late rate; format as %.",
        "Add a Slicer: PivotTable Analyze > Insert Slicer > customer_state or purchase_month_start.",
    ]),
    ("PIVOT 4 - Review score vs delivery timing", [
        "Data_Orders > Insert PivotTable (Pivot_Reviews). is_late to ROWS (0 = on time, 1 = late; blanks = not measurable).",
        "VALUES: avg_review_score (Average), order_id (Count). Filter is_valid_order = 1.",
        "Insert PivotChart > Clustered Column.",
    ]),
    ("PIVOT 5 - New vs repeat customers", [
        "Data_Customers > Insert PivotTable (Pivot_Segments). segment to ROWS.",
        "VALUES: customer_unique_id (Count), revenue (Sum, show as % of Grand Total).",
    ]),
    ("Check your pivots against the formula sheets", [
        "Grand totals of Pivot_Monthly and Pivot_Category must equal Total Revenue on KPI_Dashboard.",
        "If they differ you probably forgot the is_valid_order = 1 filter.",
    ]),
]
ws_g.write(0, 0, "How to build the PivotTables and PivotCharts", f_title)
ws_g.write(1, 0, "Python cannot create real PivotTable objects, so build these in Excel (about 5 minutes). Tables are named tbl_Orders, tbl_Items, tbl_Payments, tbl_Customers.", f_sub)
r = 3
for title, lines in steps:
    ws_g.write(r, 0, title, wb.add_format({"bold": True, "font_size": 12, "font_color": "white", "bg_color": NAVY}))
    r += 1
    for n_, ln_ in enumerate(lines, 1):
        ws_g.write(r, 0, f"{n_}. {ln_}", f_wrap)
        r += 1
    r += 1
ws_g.set_column(0, 0, 130)

# ---------------------------------------------------------------- README
readme = [
    ("Olist E-Commerce - Initial Analysis Workbook", f_title),
    ("Built by excel/build_excel_workbook.py from the cleaned tables in data/processed/ (never from the raw files).", f_sub),
    ("", None),
    ("SHEETS", f_bold),
    ("KPI_Dashboard - KPI cards and charts. Monthly_Trend / Category_Summary / State_Summary / Payment_Summary - formula-driven summaries.", None),
    ("Data_Quality - duplicates, missing values, relationship checks and the cleaning log. PivotTable_Guide - how to create real PivotTables.", None),
    ("Data_* sheets - cleaned data as Excel Tables. Change a value there and every summary recalculates.", None),
    ("", None),
    ("METRIC DEFINITIONS (identical in SQL, Python and Power BI)", f_bold),
    ("Valid order: status not canceled/unavailable AND at least one item (is_valid_order = 1).", None),
    ("Revenue: sum of item price on valid orders (freight excluded).  AOV: revenue / valid orders.", None),
    ("Customer: customer_unique_id (a real person; customer_id changes on every order).  Repeat customer: 2+ valid orders.", None),
    ("Late: delivered calendar date later than estimated date, among delivered orders with usable dates (is_late: 1 late, 0 on time, blank not measurable).", None),
    ("Review score: each order's reviews are averaged first, then averaged across orders.", None),
    ("", None),
    ("CLEANING (see sheet Data_Quality for the log)", f_bold),
    ("Only exact duplicate rows were removed. Missing delivery dates/categories were kept as missing (or labelled 'unknown'), never guessed.", None),
]
for i, (t, f) in enumerate(readme):
    ws_readme.write(i, 0, t, f) if f else ws_readme.write(i, 0, t)
ws_readme.set_column(0, 0, 150)
ws_kpi.activate()
wb.close()
print("Workbook written:", OUT)
