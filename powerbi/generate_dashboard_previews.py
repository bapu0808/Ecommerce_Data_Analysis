import matplotlib.pyplot as plt
import matplotlib.patches as patches
import pandas as pd
import numpy as np
from pathlib import Path

ROOT = Path(r"C:\Users\Injamam\OneDrive\Desktop\Ecommerce_Data_Analysis_")
PROC = ROOT / "data" / "processed"
SCREENSHOTS = ROOT / "screenshots"
SCREENSHOTS.mkdir(parents=True, exist_ok=True)

# Load processed data
orders = pd.read_csv(PROC / "fact_orders.csv")
items = pd.read_csv(PROC / "fact_order_items.csv")
payments = pd.read_csv(PROC / "fact_payments.csv")
cust = pd.read_csv(PROC / "customer_summary.csv")

# Styling constants matching Power BI spec
NAVY = "#1F3A5F"
TEAL = "#2A9D8F"
AMBER = "#E9C46A"
CORAL = "#E76F51"
BG = "#F4F6F8"
CARD_BG = "#FFFFFF"
TEXT = "#2B2D42"
MUTED = "#6C757D"

plt.rcParams["font.sans-serif"] = "Segoe UI"
plt.rcParams["axes.edgecolor"] = "#E0E0E0"
plt.rcParams["axes.linewidth"] = 0.8

# Helper to draw a KPI Card
def draw_kpi_card(ax, title, value, subtext=""):
    ax.set_facecolor(CARD_BG)
    ax.set_xticks([])
    ax.set_yticks([])
    for spine in ax.spines.values():
        spine.set_color("#D0D7DE")
        spine.set_linewidth(1)
    ax.text(0.5, 0.72, title.upper(), ha="center", va="center", fontsize=10, fontweight="bold", color=MUTED, transform=ax.transAxes)
    ax.text(0.5, 0.42, value, ha="center", va="center", fontsize=18, fontweight="bold", color=NAVY, transform=ax.transAxes)
    if subtext:
        ax.text(0.5, 0.16, subtext, ha="center", va="center", fontsize=8, color=TEAL, transform=ax.transAxes)

# ==============================================================================
# PAGE 1: Executive Overview
# ==============================================================================
fig = plt.figure(figsize=(16, 9), facecolor=BG)
gs = fig.add_gridspec(6, 6, hspace=0.45, wspace=0.35, top=0.92, bottom=0.06, left=0.05, right=0.96)

fig.text(0.05, 0.95, "Power BI | Page 1: Executive Overview", fontsize=18, fontweight="bold", color=NAVY)
fig.text(0.05, 0.925, "Olist E-Commerce Executive Performance Dashboard (2016 - 2018)", fontsize=11, color=MUTED)

# 6 KPI Cards across top row
ax_k1 = fig.add_subplot(gs[0, 0]); draw_kpi_card(ax_k1, "Total Revenue", "R$ 13.49M", "Item Price (Excl. Freight)")
ax_k2 = fig.add_subplot(gs[0, 1]); draw_kpi_card(ax_k2, "Total Orders", "98,199", "Valid Orders")
ax_k3 = fig.add_subplot(gs[0, 2]); draw_kpi_card(ax_k3, "Average Order Value", "R$ 137.42", "Mean Ticket Size")
ax_k4 = fig.add_subplot(gs[0, 3]); draw_kpi_card(ax_k4, "Total Customers", "94,983", "Unique Individuals")
ax_k5 = fig.add_subplot(gs[0, 4]); draw_kpi_card(ax_k5, "Avg Review Score", "4.12 / 5.0", "Order Grain Avg")
ax_k6 = fig.add_subplot(gs[0, 5]); draw_kpi_card(ax_k6, "Late Delivery Rate", "6.77%", "Delivered Orders")

# Chart 1: Monthly Revenue Trend (middle left)
ax_m = fig.add_subplot(gs[1:4, 0:4], facecolor=CARD_BG)
m_data = orders[orders.is_valid_order == 1].groupby("purchase_year_month").agg(rev=("revenue", "sum"), ords=("order_id", "count")).reset_index()
m_data = m_data.iloc[2:-1] # filter edge partial months
ax_m.plot(m_data["purchase_year_month"], m_data["rev"] / 1000, color=NAVY, marker="o", linewidth=2.5, markersize=5, label="Revenue (k R$)")
ax_m.set_title("Monthly Revenue Trend (R$ Thousands)", fontsize=12, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_m.set_xticks(range(len(m_data)))
ax_m.set_xticklabels(m_data["purchase_year_month"], rotation=45, ha="right", fontsize=8)
ax_m.grid(True, linestyle="--", alpha=0.5, axis="y")
ax_m.set_ylabel("Revenue (k R$)", fontsize=9, color=MUTED)

# Chart 2: Top 10 Product Categories (middle right)
ax_c = fig.add_subplot(gs[1:4, 4:6], facecolor=CARD_BG)
top_c = items[items.is_valid_order == 1].groupby("category").price.sum().sort_values(ascending=False).head(10) / 1000
top_c = top_c.iloc[::-1]
ax_c.barh(top_c.index, top_c.values, color=TEAL, height=0.65)
ax_c.set_title("Top 10 Categories by Revenue (k R$)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_c.grid(True, linestyle="--", alpha=0.5, axis="x")
ax_c.tick_params(axis="y", labelsize=8)

# Chart 3: Revenue by Top States (bottom left)
ax_s = fig.add_subplot(gs[4:6, 0:3], facecolor=CARD_BG)
st_data = orders[orders.is_valid_order == 1].groupby("customer_state").revenue.sum().sort_values(ascending=False).head(7) / 1000
ax_s.bar(st_data.index, st_data.values, color=AMBER, width=0.6)
ax_s.set_title("Revenue by Top Customer States (k R$)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_s.grid(True, linestyle="--", alpha=0.5, axis="y")
ax_s.tick_params(axis="x", labelsize=9)

# Chart 4: Order Status Breakdown (bottom right)
ax_stat = fig.add_subplot(gs[4:6, 3:6], facecolor=CARD_BG)
status_counts = orders.order_status.value_counts().head(5)
colors = [NAVY, TEAL, AMBER, CORAL, "#9E9E9E"]
ax_stat.pie(status_counts.values, labels=status_counts.index, autopct="%1.1f%%", colors=colors, startangle=140, textprops={"fontsize": 8})
ax_stat.set_title("Order Fulfillment Status Distribution", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")

plt.savefig(SCREENSHOTS / "dashboard_overview.png", dpi=200, bbox_inches="tight")
plt.close()
print("Saved dashboard_overview.png")

# ==============================================================================
# PAGE 2: Sales Analysis
# ==============================================================================
fig = plt.figure(figsize=(16, 9), facecolor=BG)
gs = fig.add_gridspec(6, 6, hspace=0.45, wspace=0.35, top=0.92, bottom=0.06, left=0.05, right=0.96)
fig.text(0.05, 0.95, "Power BI | Page 2: Sales & Revenue Analysis", fontsize=18, fontweight="bold", color=NAVY)
fig.text(0.05, 0.925, "Growth Dynamics, Category Contributions, and Pareto Distribution", fontsize=11, color=MUTED)

# KPIs
ax_s1 = fig.add_subplot(gs[0, 0:2]); draw_kpi_card(ax_s1, "Total GMV (Incl. Freight)", "R$ 15.74M", "Gross Merchandise Volume")
ax_s2 = fig.add_subplot(gs[0, 2:4]); draw_kpi_card(ax_s2, "2017 -> 2018 Growth", "+138.3%", "Like-for-like (Jan-Aug)")
ax_s3 = fig.add_subplot(gs[0, 4:6]); draw_kpi_card(ax_s3, "Top 5 Category Share", "39.8%", "Pareto Revenue Concentration")

# MoM Growth Line
ax_mom = fig.add_subplot(gs[1:4, 0:4], facecolor=CARD_BG)
m_rev = orders[orders.is_valid_order == 1].groupby("purchase_year_month").revenue.sum()
m_rev = m_rev.iloc[3:-1] # clean window
mom = m_rev.pct_change() * 100
ax_mom.bar(mom.index, mom.values, color=np.where(mom >= 0, TEAL, CORAL), width=0.55)
ax_mom.axhline(0, color=NAVY, linewidth=1)
ax_mom.set_title("Month-over-Month Revenue Growth (%)", fontsize=12, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_mom.set_xticklabels(mom.index, rotation=45, ha="right", fontsize=8)
ax_mom.set_ylabel("MoM Growth %", fontsize=9, color=MUTED)
ax_mom.grid(True, linestyle="--", alpha=0.5, axis="y")

# Yearly Revenue
ax_yr = fig.add_subplot(gs[1:4, 4:6], facecolor=CARD_BG)
y_rev = orders[orders.is_valid_order == 1].groupby("purchase_year").revenue.sum() / 1e6
ax_yr.bar([str(y) for y in y_rev.index], y_rev.values, color=[MUTED, NAVY, TEAL], width=0.55)
ax_yr.set_title("Yearly Revenue (Million R$)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
for i, v in enumerate(y_rev.values):
    ax_yr.text(i, v + 0.1, f"R$ {v:.2f}M", ha="center", fontsize=9, fontweight="bold")
ax_yr.grid(True, linestyle="--", alpha=0.5, axis="y")

# Category Pareto
ax_par = fig.add_subplot(gs[4:6, 0:6], facecolor=CARD_BG)
cats = items[items.is_valid_order == 1].groupby("category").price.sum().sort_values(ascending=False) / 1000
cum_pct = (cats.cumsum() / cats.sum()) * 100
top15 = cats.head(15)
ax_par.bar(top15.index, top15.values, color=NAVY, width=0.6, label="Revenue (k R$)")
ax_par2 = ax_par.twinx()
ax_par2.plot(top15.index, cum_pct.head(15), color=CORAL, marker="s", linewidth=2, label="Cumulative Share %")
ax_par2.axhline(80, color=MUTED, linestyle=":")
ax_par.set_title("Top 15 Categories Revenue & Cumulative Pareto Share (%)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_par.set_xticklabels(top15.index, rotation=30, ha="right", fontsize=8)
ax_par.set_ylabel("Revenue (k R$)", fontsize=9, color=MUTED)
ax_par2.set_ylabel("Cumulative %", fontsize=9, color=CORAL)
ax_par2.set_ylim(0, 105)

plt.savefig(SCREENSHOTS / "sales_analysis.png", dpi=200, bbox_inches="tight")
plt.close()
print("Saved sales_analysis.png")

# ==============================================================================
# PAGE 3: Customer Analysis
# ==============================================================================
fig = plt.figure(figsize=(16, 9), facecolor=BG)
gs = fig.add_gridspec(6, 6, hspace=0.45, wspace=0.35, top=0.92, bottom=0.06, left=0.05, right=0.96)
fig.text(0.05, 0.95, "Power BI | Page 3: Customer Behavior & Segmentation", fontsize=18, fontweight="bold", color=NAVY)
fig.text(0.05, 0.925, "Repeat Purchase Analysis, Customer Lifetime Segments & Geographic Dispersion", fontsize=11, color=MUTED)

# KPIs
ax_c1 = fig.add_subplot(gs[0, 0:2]); draw_kpi_card(ax_c1, "Repeat Customers", "2,887", "Bought 2+ Times")
ax_c2 = fig.add_subplot(gs[0, 2:4]); draw_kpi_card(ax_c2, "Repeat Customer Rate", "3.04%", "Baseline Retention")
ax_c3 = fig.add_subplot(gs[0, 4:6]); draw_kpi_card(ax_c3, "Repeat Revenue Share", "5.56%", "R$ 750,468 of Total")

# Customer Segments Pie
ax_seg = fig.add_subplot(gs[1:4, 0:3], facecolor=CARD_BG)
seg_counts = cust["segment"].value_counts()
ax_seg.pie(seg_counts.values, labels=seg_counts.index, autopct="%1.1f%%", colors=[NAVY, TEAL, AMBER, CORAL], startangle=140, textprops={"fontsize": 8})
ax_seg.set_title("Customer Segmentation Breakdown (RFM)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")

# New vs Repeat Orders Monthly
ax_nvr = fig.add_subplot(gs[1:4, 3:6], facecolor=CARD_BG)
nvr = orders[orders.is_valid_order == 1].groupby(["purchase_year_month", "is_repeat_order"]).size().unstack(fill_value=0)
nvr = nvr.iloc[2:-1]
ax_nvr.bar(nvr.index, nvr[0], label="New Customers", color=NAVY, width=0.6)
ax_nvr.bar(nvr.index, nvr[1], bottom=nvr[0], label="Repeat Customers", color=CORAL, width=0.6)
ax_nvr.set_title("Monthly Orders: New vs. Repeat Customers", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_nvr.set_xticklabels(nvr.index, rotation=45, ha="right", fontsize=8)
ax_nvr.legend(fontsize=8)
ax_nvr.grid(True, linestyle="--", alpha=0.5, axis="y")

# Customer Distribution by State
ax_cst = fig.add_subplot(gs[4:6, 0:6], facecolor=CARD_BG)
top_st_cust = cust.state.value_counts().head(12)
ax_cst.bar(top_st_cust.index, top_st_cust.values, color=TEAL, width=0.6)
ax_cst.set_title("Customer Count by Top 12 States", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_cst.grid(True, linestyle="--", alpha=0.5, axis="y")
for i, v in enumerate(top_st_cust.values):
    ax_cst.text(i, v + 400, f"{v:,}", ha="center", fontsize=8)

plt.savefig(SCREENSHOTS / "customer_analysis.png", dpi=200, bbox_inches="tight")
plt.close()
print("Saved customer_analysis.png")

# ==============================================================================
# PAGE 4: Product Analysis
# ==============================================================================
fig = plt.figure(figsize=(16, 9), facecolor=BG)
gs = fig.add_gridspec(6, 6, hspace=0.45, wspace=0.35, top=0.92, bottom=0.06, left=0.05, right=0.96)
fig.text(0.05, 0.95, "Power BI | Page 4: Product & Category Analysis", fontsize=18, fontweight="bold", color=NAVY)
fig.text(0.05, 0.925, "Volume vs Ticket Size, Item Performance, and Category Review Ratings", fontsize=11, color=MUTED)

# KPIs
ax_p1 = fig.add_subplot(gs[0, 0:2]); draw_kpi_card(ax_p1, "Items Sold", "110,197", "Total Quantity")
ax_p2 = fig.add_subplot(gs[0, 2:4]); draw_kpi_card(ax_p2, "Avg Item Price", "R$ 120.65", "Per Individual Item")
ax_p3 = fig.add_subplot(gs[0, 4:6]); draw_kpi_card(ax_p3, "Active Categories", "74", "Product Verticals")

# Price vs Volume Scatter
ax_sc = fig.add_subplot(gs[1:4, 0:4], facecolor=CARD_BG)
cat_summary = items[items.is_valid_order == 1].groupby("category").agg(rev=("price", "sum"), units=("order_item_id", "count"), avg_price=("price", "mean")).reset_index()
ax_sc.scatter(cat_summary["units"], cat_summary["avg_price"], s=cat_summary["rev"] / 5000, color=NAVY, alpha=0.6, edgecolors="white")
ax_sc.set_title("Category Volume vs. Average Price (Bubble Size = Revenue)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_sc.set_xlabel("Units Sold", fontsize=9, color=MUTED)
ax_sc.set_ylabel("Average Item Price (R$)", fontsize=9, color=MUTED)
ax_sc.grid(True, linestyle="--", alpha=0.5)

# Highlight outliers
for _, r in cat_summary.sort_values("rev", ascending=False).head(5).iterrows():
    ax_sc.annotate(r["category"], (r["units"], r["avg_price"]), fontsize=7, fontweight="bold", color=CORAL, xytext=(5, 5), textcoords="offset points")

# Top Items by Units
ax_iu = fig.add_subplot(gs[1:4, 4:6], facecolor=CARD_BG)
top_items_u = cat_summary.sort_values("units", ascending=False).head(8)
ax_iu.barh(top_items_u["category"], top_items_u["units"], color=AMBER, height=0.6)
ax_iu.set_title("Top 8 Categories by Units Sold", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_iu.grid(True, linestyle="--", alpha=0.5, axis="x")
ax_iu.tick_params(axis="y", labelsize=8)
ax_iu.invert_yaxis()

# Category Average Review Score (Bottom full)
ax_cr = fig.add_subplot(gs[4:6, 0:6], facecolor=CARD_BG)
cat_rev = items.merge(orders[["order_id", "avg_review_score"]], on="order_id")
cat_rev_avg = cat_rev.groupby("category").agg(score=("avg_review_score", "mean"), cnt=("order_id", "count")).query("cnt >= 300").sort_values("score")
bot_top = pd.concat([cat_rev_avg.head(6), cat_rev_avg.tail(6)])
colors = [CORAL]*6 + [TEAL]*6
ax_cr.bar(bot_top.index, bot_top["score"], color=colors, width=0.55)
ax_cr.axhline(4.12, color=NAVY, linestyle="--", label="Catalog Average (4.12)")
ax_cr.set_title("Category Satisfaction: Lowest 6 vs Highest 6 Rated Categories (min 300 items)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_cr.set_xticklabels(bot_top.index, rotation=25, ha="right", fontsize=8)
ax_cr.set_ylim(3.0, 4.6)
ax_cr.grid(True, linestyle="--", alpha=0.5, axis="y")
ax_cr.legend(fontsize=8)

plt.savefig(SCREENSHOTS / "product_analysis.png", dpi=200, bbox_inches="tight")
plt.close()
print("Saved product_analysis.png")

# ==============================================================================
# PAGE 5: Payment & Delivery Analysis
# ==============================================================================
fig = plt.figure(figsize=(16, 9), facecolor=BG)
gs = fig.add_gridspec(6, 6, hspace=0.45, wspace=0.35, top=0.92, bottom=0.06, left=0.05, right=0.96)
fig.text(0.05, 0.95, "Power BI | Page 5: Payment Methods & Delivery Performance", fontsize=18, fontweight="bold", color=NAVY)
fig.text(0.05, 0.925, "Logistics Timelines, Lateness Impact on Customer Satisfaction, and Payment Behavior", fontsize=11, color=MUTED)

# KPIs
ax_d1 = fig.add_subplot(gs[0, 0:2]); draw_kpi_card(ax_d1, "Avg Delivery Days", "12.56 Days", "Actual Transit Time")
ax_d2 = fig.add_subplot(gs[0, 2:4]); draw_kpi_card(ax_d2, "Promised Delivery", "23.74 Days", "Estimated SLA Window")
ax_d3 = fig.add_subplot(gs[0, 4:6]); draw_kpi_card(ax_d3, "Review Gap (Late vs On-time)", "-2.02 Stars", "4.29 (On-time) vs 2.27 (Late)")

# Payment Type Distribution
ax_pm = fig.add_subplot(gs[1:4, 0:2], facecolor=CARD_BG)
pt = payments.groupby("payment_type").payment_value.sum().sort_values(ascending=False)
ax_pm.bar(pt.index, pt.values / 1e6, color=[NAVY, TEAL, AMBER, CORAL, MUTED], width=0.55)
ax_pm.set_title("Payment Method Value (M R$)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_pm.set_xticklabels(pt.index, rotation=25, ha="right", fontsize=8)
ax_pm.grid(True, linestyle="--", alpha=0.5, axis="y")

# Installments Distribution
ax_inst = fig.add_subplot(gs[1:4, 2:4], facecolor=CARD_BG)
inst_data = payments[payments.payment_type == "credit_card"].payment_installments.clip(upper=10).value_counts().sort_index()
ax_inst.bar([str(i) for i in inst_data.index], inst_data.values, color=NAVY, width=0.6)
ax_inst.set_title("Credit Card Installments Breakdown", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_inst.grid(True, linestyle="--", alpha=0.5, axis="y")
ax_inst.tick_params(axis="x", labelsize=8)

# Delay Days vs Review Score (THE KEY CHART)
ax_dr = fig.add_subplot(gs[1:4, 4:6], facecolor=CARD_BG)
score_by_bucket = orders[orders.is_delivered == 1].groupby("delay_bucket", observed=False)["avg_review_score"].mean()
colors_b = [TEAL, TEAL, TEAL, AMBER, CORAL, CORAL]
ax_dr.barh(range(len(score_by_bucket)), score_by_bucket.values, color=colors_b, height=0.6)
ax_dr.set_yticks(range(len(score_by_bucket)))
ax_dr.set_yticklabels(score_by_bucket.index, fontsize=7)
ax_dr.set_xlim(1, 5)
ax_dr.set_title("Avg Review Score by Delivery Delay Bucket", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
for i, v in enumerate(score_by_bucket.values):
    if not np.isnan(v):
        ax_dr.text(v + 0.05, i, f"{v:.2f}", va="center", fontsize=8, fontweight="bold")
ax_dr.grid(True, linestyle="--", alpha=0.5, axis="x")

# Late Rate by State
ax_ls = fig.add_subplot(gs[4:6, 0:6], facecolor=CARD_BG)
st_late = orders[orders.is_delivered == 1].groupby("customer_state").agg(late_pct=("is_late", lambda s: s.mean() * 100), cnt=("order_id", "count")).query("cnt >= 100").sort_values("late_pct", ascending=False)
ax_ls.bar(st_late.index, st_late["late_pct"], color=np.where(st_late["late_pct"] > 10, CORAL, TEAL), width=0.6)
ax_ls.axhline(6.77, color=NAVY, linestyle="--", label="National Average Late Rate (6.77%)")
ax_ls.set_title("Late Delivery Rate (%) by State (Min 100 orders)", fontsize=11, fontweight="bold", color=NAVY, pad=10, loc="left")
ax_ls.set_ylabel("Late Orders %", fontsize=9, color=MUTED)
ax_ls.grid(True, linestyle="--", alpha=0.5, axis="y")
ax_ls.legend(fontsize=8)
ax_ls.tick_params(axis="x", labelsize=8)

plt.savefig(SCREENSHOTS / "payment_delivery_analysis.png", dpi=200, bbox_inches="tight")
plt.close()
print("Saved payment_delivery_analysis.png")
