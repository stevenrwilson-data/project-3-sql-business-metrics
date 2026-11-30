import json
from pathlib import Path

import pandas as pd
import plotly.graph_objects as go
from plotly.offline import plot


# ============================================================
# 0. PROJECT SETTINGS
# ============================================================

PROJECT_TITLE = "AdventureWorks Business Intelligence"
BASE_DIR = Path(__file__).resolve().parent
OUTPUT_FILE = BASE_DIR / "adventureworks_dashboard.html"
WRITEUP_FILE = BASE_DIR / "adventureworks_writeup.html"

JSON_FILES = {
    "sales": "02_sales_performance.json",
    "products": "03_products.json",
    "customers": "04_customers.json",
    "geography": "05_geography.json",
    "salespeople": "06_salespeople.json",
    "findings": "07_findings.json",
}

# AdventureWorks2022 validation query (08_validation_checks.sql):
# 295 products have FinishedGoodsFlag = 1 and are sellable.
SELLABLE_PRODUCTS = 295


# ============================================================
# 1. VISUAL THEME
# ============================================================

BRAND_COLORS = [
    "#E0D68A",  # sand
    "#F7A399",  # salmon
    "#8E443D",  # brick
    "#2C5E4F",  # moss
]

THEME_BACKGROUND = "#041F2C"
THEME_TEXT = "#F7A399"
THEME_PLOT_TEXT = "#F4F0E6"
THEME_TITLE_TEXT = "#E0D68A"
THEME_GRID = "rgba(247, 163, 153, 0.24)"
THEME_AXIS = "rgba(247, 163, 153, 0.42)"

THEME_BODY_FONT = "Montserrat"
THEME_TITLE_FONT = "Archivo Black"

THEME_CARD_BACKGROUND = "rgba(247, 163, 153, 0.060)"
THEME_CHART_BACKGROUND = "rgba(255, 255, 255, 0.050)"
THEME_CARD_BORDER = "rgba(247, 163, 153, 0.24)"
THEME_MUTED_TEXT = "#F9DDD7"

THEME_PRIMARY = "#E0D68A"
THEME_SECONDARY = "#F7A399"
THEME_TERTIARY = "#8E443D"
THEME_ACCENT = "#8E443D"
THEME_HIGHLIGHT = "#F7A399"
THEME_EDGE = "rgba(247, 163, 153, 0.42)"

THEME_CHART_HEIGHT = 460
THEME_TITLE_SIZE = 22
THEME_AXIS_TITLE_SIZE = 14
THEME_TICK_SIZE = 12
THEME_LEGEND_SIZE = 12

THEME_LINE_WIDTH = 3
THEME_MARKER_SIZE = 8
THEME_BAR_GAP = 0.24


# ============================================================
# 2. DASHBOARD CONFIGURATION
# ============================================================

DASHBOARD_CONFIG = {
    "subtitle": (
        "SQL-driven business analysis rendered as an interactive reporting interface."
    ),

    "kpis": [
        {
            "label": "Full-Period Revenue",
            "field": "TotalRevenue",
            "format": "currency",
        },
        {
            "label": "Full-Period Orders",
            "field": "SalesOrders",
            "format": "integer",
        },
        {
            "label": "Customers With Orders",
            "field": "CustomersWithOrders",
            "format": "integer",
        },
        {
            "label": "Full-Period Avg Order",
            "field": "AverageOrderValue",
            "format": "currency",
        },
    ],

    "sections": [
        "monthly_revenue",
        "channel_performance",
        "product_categories",
        "territories",
        "salespeople",
        "top_products",
    ],
}


# ============================================================
# 3. DATA LOADING
# ============================================================

def load_json_file(path):
    with open(path, "r", encoding="utf-8") as file:
        return json.load(file)


def load_project_data():
    data = {}

    for key, filename in JSON_FILES.items():
        path = BASE_DIR / filename

        if not path.exists():
            raise FileNotFoundError(
                f"Required data file not found: {filename}"
            )

        data[key] = load_json_file(path)

    return data


def validate_findings(data):
    required_sections = [
        "executive_kpis",
        "sales_channel_summary",
        "product_category_summary",
        "top_products",
        "customer_summary",
        "customer_revenue_concentration",
        "geographic_summary",
        "salesperson_summary",
        "clean_monthly_trend",
        "monthly_channel_trend",
        "data_coverage_notes",
    ]

    missing = [
        section
        for section in required_sections
        if section not in data
    ]

    if missing:
        raise ValueError(
            "07_findings.json is missing expected sections: "
            + ", ".join(missing)
        )


# ============================================================
# 4. FORMATTING HELPERS
# ============================================================

def format_value(value, format_type):
    if value is None:
        return "—"

    if format_type == "currency":
        if abs(value) >= 1_000_000:
            return f"${value / 1_000_000:,.1f}M"

        if abs(value) >= 1_000:
            return f"${value / 1_000:,.1f}K"

        return f"${value:,.2f}"

    if format_type == "integer":
        return f"{int(value):,}"

    if format_type == "percent":
        return f"{value:,.1f}%"

    return str(value)


def currency(value):
    if pd.isna(value):
        return "—"

    return f"${value:,.0f}"


def percent(value):
    if pd.isna(value):
        return "—"

    return f"{value:,.1f}%"


# ============================================================
# 5. SHARED PLOTLY THEME
# ============================================================

def apply_plot_theme(
    figure,
    title,
    x_title="",
    y_title="",
    legend_title="",
):
    figure.update_layout(
        title={
            "text": title,
            "font": {
                "family": THEME_TITLE_FONT,
                "size": THEME_TITLE_SIZE,
                "color": THEME_TITLE_TEXT,
            },
            "x": 0.02,
            "xanchor": "left",
        },

        font={
            "family": THEME_BODY_FONT,
            "size": THEME_TICK_SIZE,
            "color": THEME_PLOT_TEXT,
        },

        paper_bgcolor=THEME_CHART_BACKGROUND,
        plot_bgcolor=THEME_CHART_BACKGROUND,

        colorway=BRAND_COLORS,

        height=THEME_CHART_HEIGHT,

        margin={
            "l": 65,
            "r": 30,
            "t": 75,
            "b": 60,
        },

        hoverlabel={
            "bgcolor": THEME_BACKGROUND,
            "bordercolor": THEME_TITLE_TEXT,
            "font": {
                "family": THEME_BODY_FONT,
                "color": THEME_PLOT_TEXT,
            },
        },

        legend={
            "title": {
                "text": legend_title,
                "font": {
                    "family": THEME_BODY_FONT,
                    "size": THEME_LEGEND_SIZE,
                    "color": THEME_PLOT_TEXT,
                },
            },
            "font": {
                "family": THEME_BODY_FONT,
                "size": THEME_LEGEND_SIZE,
                "color": THEME_PLOT_TEXT,
            },
            "bgcolor": "rgba(0,0,0,0)",
            "borderwidth": 0,
        },

        bargap=THEME_BAR_GAP,
    )

    figure.update_xaxes(
        title={
            "text": x_title,
            "font": {
                "family": THEME_BODY_FONT,
                "size": THEME_AXIS_TITLE_SIZE,
                "color": THEME_PLOT_TEXT,
            },
        },

        tickfont={
            "family": THEME_BODY_FONT,
            "size": THEME_TICK_SIZE,
            "color": THEME_PLOT_TEXT,
        },

        linecolor=THEME_AXIS,
        tickcolor=THEME_AXIS,

        gridcolor=THEME_GRID,
        gridwidth=0.5,

        zeroline=False,
    )

    figure.update_yaxes(
        title={
            "text": y_title,
            "font": {
                "family": THEME_BODY_FONT,
                "size": THEME_AXIS_TITLE_SIZE,
                "color": THEME_PLOT_TEXT,
            },
        },

        tickfont={
            "family": THEME_BODY_FONT,
            "size": THEME_TICK_SIZE,
            "color": THEME_PLOT_TEXT,
        },

        linecolor=THEME_AXIS,
        tickcolor=THEME_AXIS,

        gridcolor=THEME_GRID,
        gridwidth=0.5,

        zeroline=False,
    )

    return figure


def plot_to_html(figure):
    return plot(
        figure,
        output_type="div",
        include_plotlyjs=False,
        config={
            "displaylogo": False,
            "responsive": True,
            "scrollZoom": False,
        },
    )


# ============================================================
# 6. HTML COMPONENTS
# ============================================================

def render_kpi_cards(kpis, config):
    cards = []

    for item in config:
        value = kpis.get(item["field"])

        cards.append(
            f"""
            <div class="kpi-card">
                <div class="kpi-label">
                    {item["label"]}
                </div>

                <div class="kpi-value">
                    {format_value(value, item["format"])}
                </div>
            </div>
            """
        )

    return "\n".join(cards)


def render_section(title, body, description=None):
    description_html = ""

    if description:
        description_html = (
            f'<p class="section-description">{description}</p>'
        )

    return f"""
    <section class="dashboard-section">
        <div class="section-header">
            <h2>{title}</h2>
            {description_html}
        </div>

        {body}
    </section>
    """


def render_table(
    dataframe,
    columns,
    column_labels=None,
    formatters=None,
):
    column_labels = column_labels or {}
    formatters = formatters or {}

    header_cells = []

    for column in columns:
        label = column_labels.get(column, column)
        header_cells.append(f"<th>{label}</th>")

    rows = []

    for _, row in dataframe.iterrows():
        cells = []

        for column in columns:
            value = row[column]

            if column in formatters:
                value = formatters[column](value)

            cells.append(f"<td>{value}</td>")

        rows.append(
            "<tr>"
            + "".join(cells)
            + "</tr>"
        )

    return f"""
    <div class="table-wrapper">
        <table class="data-table">
            <thead>
                <tr>
                    {''.join(header_cells)}
                </tr>
            </thead>

            <tbody>
                {''.join(rows)}
            </tbody>
        </table>
    </div>
    """


# ============================================================
# 7. DATA PREPARATION
# ============================================================

def prepare_monthly_trend(findings):
    dataframe = pd.DataFrame(
        findings["clean_monthly_trend"]
    )

    dataframe["Date"] = pd.to_datetime(
        dict(
            year=dataframe["SalesYear"],
            month=dataframe["SalesMonth"],
            day=1,
        )
    )

    return dataframe


def prepare_channel_summary(findings):
    return pd.DataFrame(
        findings["sales_channel_summary"]
    )


def prepare_product_categories(findings):
    return pd.DataFrame(
        findings["product_category_summary"]
    )


def prepare_geography(findings):
    return pd.DataFrame(
        findings["geographic_summary"]
    )


def prepare_salespeople(findings):
    return pd.DataFrame(
        findings["salesperson_summary"]
    )


def prepare_top_products(findings):
    return pd.DataFrame(
        findings["top_products"]
    )


# ============================================================
# 8. CHARTS
# ============================================================

def build_monthly_revenue_chart(dataframe):
    figure = go.Figure()

    figure.add_trace(
        go.Scatter(
            x=dataframe["Date"],
            y=dataframe["TotalRevenue"],
            mode="lines+markers",
            name="Revenue",
            line={
                "color": THEME_PRIMARY,
                "width": THEME_LINE_WIDTH,
            },
            marker={
                "color": THEME_PRIMARY,
                "size": THEME_MARKER_SIZE,
            },
            hovertemplate=(
                "<b>%{x|%B %Y}</b><br>"
                "Revenue: $%{y:,.0f}"
                "<extra></extra>"
            ),
        )
    )

    apply_plot_theme(
        figure,
        title="Monthly Revenue — Complete Analysis Window",
        x_title="",
        y_title="Revenue",
    )

    figure.update_yaxes(
        tickprefix="$",
        tickformat="~s",
    )

    figure.update_xaxes(
        showgrid=False,
    )

    return figure


def build_channel_chart(dataframe):
    figure = go.Figure()

    figure.add_trace(
        go.Bar(
            x=dataframe["SalesChannel"],
            y=dataframe["OrderSharePct"],
            name="Order Share",
            marker_color=THEME_PRIMARY,
            hovertemplate=(
                "<b>%{x}</b><br>"
                "Order share: %{y:.1f}%"
                "<extra></extra>"
            ),
        )
    )

    figure.add_trace(
        go.Bar(
            x=dataframe["SalesChannel"],
            y=dataframe["RevenueSharePct"],
            name="Revenue Share",
            marker_color=THEME_SECONDARY,
            hovertemplate=(
                "<b>%{x}</b><br>"
                "Revenue share: %{y:.1f}%"
                "<extra></extra>"
            ),
        )
    )

    figure.update_layout(
        barmode="group",
    )

    apply_plot_theme(
        figure,
        title="Order Share vs Revenue Share",
        x_title="Sales Channel",
        y_title="Percent",
    )

    figure.update_xaxes(
        showgrid=False,
    )

    return figure


def build_category_chart(dataframe):
    dataframe = dataframe.sort_values(
        "ProductRevenue",
        ascending=True,
    )

    figure = go.Figure()

    figure.add_trace(
        go.Bar(
            x=dataframe["ProductRevenue"],
            y=dataframe["CategoryName"],
            orientation="h",
            marker_color=THEME_TERTIARY,
            hovertemplate=(
                "<b>%{y}</b><br>"
                "Revenue: $%{x:,.0f}"
                "<extra></extra>"
            ),
        )
    )

    apply_plot_theme(
        figure,
        title="Product Revenue by Category",
        x_title="Product Revenue",
        y_title="",
    )

    figure.update_xaxes(
        tickprefix="$",
        tickformat="~s",
    )

    figure.update_yaxes(
        showgrid=False,
    )

    return figure


def build_territory_chart(dataframe):
    dataframe = dataframe.sort_values(
        "TotalRevenue",
        ascending=True,
    )

    figure = go.Figure()

    figure.add_trace(
        go.Bar(
            x=dataframe["TotalRevenue"],
            y=dataframe["TerritoryName"],
            orientation="h",
            marker_color=THEME_PRIMARY,
            hovertemplate=(
                "<b>%{y}</b><br>"
                "Revenue: $%{x:,.0f}"
                "<extra></extra>"
            ),
        )
    )

    apply_plot_theme(
        figure,
        title="Revenue by Sales Territory",
        x_title="Revenue",
        y_title="",
    )

    figure.update_xaxes(
        tickprefix="$",
        tickformat="~s",
    )

    figure.update_yaxes(
        showgrid=False,
    )

    return figure


def build_salesperson_chart(dataframe):
    chart_data = (
        dataframe
        .sort_values("TotalRevenue", ascending=True)
        .tail(10)
        .copy()
    )

    chart_data["DisplayName"] = chart_data["SalesPersonName"].replace(
        {
            "Ranjit Varkey Chudukatil": "Ranjit Varkey Chud…",
        }
    )

    figure = go.Figure()

    figure.add_trace(
        go.Bar(
            x=chart_data["TotalRevenue"],
            y=chart_data["DisplayName"],
            customdata=chart_data[["SalesPersonName"]],
            orientation="h",
            marker_color=THEME_SECONDARY,
            hovertemplate=(
                "<b>%{customdata[0]}</b><br>"
                "Revenue: $%{x:,.0f}"
                "<extra></extra>"
            ),
        )
    )

    apply_plot_theme(
        figure,
        title="Top 10 Salespeople by Revenue",
        x_title="Revenue",
        y_title="",
    )

    figure.update_xaxes(
        tickprefix="$",
        tickformat="~s",
    )

    figure.update_yaxes(
        showgrid=False,
        tickfont={
            "family": THEME_BODY_FONT,
            "size": THEME_TICK_SIZE - 2,
            "color": THEME_PLOT_TEXT,
        },
    )

    return figure


def build_top_products_chart(dataframe):
    chart_data = dataframe.sort_values(
        "ProductRevenue",
        ascending=True,
    )

    figure = go.Figure()

    figure.add_trace(
        go.Bar(
            x=chart_data["ProductRevenue"],
            y=chart_data["ProductName"],
            orientation="h",
            marker_color=THEME_TERTIARY,
            hovertemplate=(
                "<b>%{y}</b><br>"
                "Revenue: $%{x:,.0f}"
                "<extra></extra>"
            ),
        )
    )

    apply_plot_theme(
        figure,
        title="Top Products by Revenue",
        x_title="Revenue",
        y_title="",
    )

    figure.update_xaxes(
        tickprefix="$",
        tickformat="~s",
    )

    figure.update_yaxes(
        showgrid=False,
    )

    return figure


# ============================================================
# 9. DASHBOARD SECTIONS
# ============================================================

def build_monthly_revenue_section(findings):
    dataframe = prepare_monthly_trend(findings)
    figure = build_monthly_revenue_chart(dataframe)

    return render_section(
        "Sales Performance",
        plot_to_html(figure),
        (
            "Monthly revenue across the 36 complete months "
            "from June 2011 through May 2014."
        ),
    )


def build_channel_section(findings):
    dataframe = prepare_channel_summary(findings)
    figure = build_channel_chart(dataframe)

    order_table = render_table(
        dataframe,
        columns=[
            "SalesChannel",
            "SalesOrders",
            "OrderSharePct",
        ],
        column_labels={
            "SalesChannel": "Channel",
            "SalesOrders": "Orders",
            "OrderSharePct": "Order Share",
        },
        formatters={
            "SalesOrders": lambda x: f"{int(x):,}",
            "OrderSharePct": percent,
        },
    )

    revenue_table = render_table(
        dataframe,
        columns=[
            "SalesChannel",
            "TotalRevenue",
            "RevenueSharePct",
            "AverageOrderValue",
        ],
        column_labels={
            "SalesChannel": "Channel",
            "TotalRevenue": "Revenue",
            "RevenueSharePct": "Rev Share",
            "AverageOrderValue": "Avg Order",
        },
        formatters={
            "TotalRevenue": currency,
            "RevenueSharePct": percent,
            "AverageOrderValue": currency,
        },
    )

    body = f"""
    <div class="split-layout">
        <div class="chart-panel">
            {plot_to_html(figure)}
        </div>

        <div class="table-panel channel-tables">
            <div class="channel-table-block">
                <div class="channel-table-title">Order Mix</div>
                {order_table}
            </div>

            <div class="channel-table-block">
                <div class="channel-table-title">Revenue Mix</div>
                {revenue_table}
            </div>
        </div>
    </div>
    """

    return render_section(
        "Sales Channels",
        body,
        (
            "Online sales dominate order volume while the "
            "sales-assisted channel dominates revenue."
        ),
    )


def build_product_section(findings):
    dataframe = prepare_product_categories(findings)
    figure = build_category_chart(dataframe)

    table = render_table(
        dataframe,
        columns=[
            "CategoryName",
            "ProductsSold",
            "UnitsSold",
            "ProductRevenue",
            "RevenueSharePct",
        ],
        column_labels={
            "CategoryName": "Category",
            "ProductsSold": "Products",
            "UnitsSold": "Units",
            "ProductRevenue": "Revenue",
            "RevenueSharePct": "Revenue Share",
        },
        formatters={
            "ProductsSold": lambda x: f"{int(x):,}",
            "UnitsSold": lambda x: f"{int(x):,}",
            "ProductRevenue": currency,
            "RevenueSharePct": percent,
        },
    )

    body = f"""
    <div class="split-layout">
        <div class="chart-panel">
            {plot_to_html(figure)}
        </div>

        <div class="table-panel">
            {table}
        </div>
    </div>
    """

    return render_section(
        "Product Mix",
        body,
        (
            "Revenue contribution and unit volume across "
            "AdventureWorks product categories."
        ),
    )


def build_territory_section(findings):
    dataframe = prepare_geography(findings)
    figure = build_territory_chart(dataframe)

    table = render_table(
        dataframe,
        columns=[
            "TerritoryName",
            "TerritoryGroup",
            "SalesOrders",
            "Customers",
            "TotalRevenue",
            "RevenueSharePct",
        ],
        column_labels={
            "TerritoryName": "Territory",
            "TerritoryGroup": "Region",
            "SalesOrders": "Orders",
            "Customers": "Customers",
            "TotalRevenue": "Revenue",
            "RevenueSharePct": "Share",
        },
        formatters={
            "SalesOrders": lambda x: f"{int(x):,}",
            "Customers": lambda x: f"{int(x):,}",
            "TotalRevenue": currency,
            "RevenueSharePct": percent,
        },
    )

    body = f"""
    <div class="split-layout">
        <div class="chart-panel">
            {plot_to_html(figure)}
        </div>

        <div class="table-panel">
            {table}
        </div>
    </div>
    """

    return render_section(
        "Geographic Performance",
        body,
        (
            "Revenue, order volume, and customer activity "
            "across sales territories."
        ),
    )


def build_salesperson_section(findings):
    dataframe = prepare_salespeople(findings)
    figure = build_salesperson_chart(dataframe)
    top_ten = dataframe.head(10).copy()

    activity_table = render_table(
        top_ten,
        columns=[
            "SalesPersonName",
            "SalesOrders",
            "Customers",
        ],
        column_labels={
            "SalesPersonName": "Salesperson",
            "SalesOrders": "Orders",
            "Customers": "Customers",
        },
        formatters={
            "SalesOrders": lambda x: f"{int(x):,}",
            "Customers": lambda x: f"{int(x):,}",
        },
    )

    revenue_table = render_table(
        top_ten,
        columns=[
            "SalesPersonName",
            "TotalRevenue",
            "AverageOrderValue",
        ],
        column_labels={
            "SalesPersonName": "Salesperson",
            "TotalRevenue": "Revenue",
            "AverageOrderValue": "Avg Order",
        },
        formatters={
            "TotalRevenue": currency,
            "AverageOrderValue": currency,
        },
    )

    body = f"""
    <div class="split-layout">
        <div class="chart-panel">
            {plot_to_html(figure)}
        </div>

        <div class="table-panel compact-table-stack">
            <div class="compact-table-block">
                <div class="channel-table-title">Sales Activity</div>
                {activity_table}
            </div>

            <div class="compact-table-block">
                <div class="channel-table-title">Revenue</div>
                {revenue_table}
            </div>
        </div>
    </div>
    """

    return render_section(
        "Top 10 Salespeople",
        body,
        (
            "Highest-revenue salespeople within the sales-assisted channel. Charts and tables show 10 of 17 salespeople."
        ),
    )


def build_top_products_section(findings):
    dataframe = prepare_top_products(findings)
    figure = build_top_products_chart(dataframe)

    table = render_table(
        dataframe,
        columns=[
            "ProductName",
            "SubcategoryName",
            "UnitsSold",
            "ProductRevenue",
        ],
        column_labels={
            "ProductName": "Product",
            "SubcategoryName": "Subcategory",
            "UnitsSold": "Units",
            "ProductRevenue": "Revenue",
        },
        formatters={
            "UnitsSold": lambda x: f"{int(x):,}",
            "ProductRevenue": currency,
        },
    )

    body = f"""
    <div class="split-layout">
        <div class="chart-panel">
            {plot_to_html(figure)}
        </div>

        <div class="table-panel dense-table">
            {table}
        </div>
    </div>
    """

    return render_section(
        "Top Products",
        body,
        "Ten highest-revenue products across the sales dataset.",
    )


def build_customer_concentration_section(findings):
    concentration = (
        findings["customer_revenue_concentration"]
    )

    body = f"""
    <div class="concentration-grid">

        <div class="mini-kpi">
            <div class="mini-kpi-value">
                {concentration["Top10RevenueSharePct"]:.1f}%
            </div>
            <div class="mini-kpi-label">
                Revenue from Top 10 Customers
            </div>
        </div>

        <div class="mini-kpi">
            <div class="mini-kpi-value">
                {concentration["Top50RevenueSharePct"]:.1f}%
            </div>
            <div class="mini-kpi-label">
                Revenue from Top 50 Customers
            </div>
        </div>

        <div class="mini-kpi">
            <div class="mini-kpi-value">
                {concentration["Top100RevenueSharePct"]:.1f}%
            </div>
            <div class="mini-kpi-label">
                Revenue from Top 100 Customers
            </div>
        </div>

    </div>
    """

    return render_section(
        "Customer Revenue Concentration",
        body,
        (
            "Share of company revenue generated by the "
            "highest-value customers."
        ),
    )




# ============================================================
# 10. SUPPORTING ANALYSIS + REPORTING WORKFLOW
# ============================================================

def prepare_monthly_channel_orders(sales):
    dataframe = pd.DataFrame(
        sales["monthly_sales_by_channel"]
    ).copy()

    dataframe["Date"] = pd.to_datetime(
        {
            "year": dataframe["SalesYear"],
            "month": dataframe["SalesMonth"],
            "day": 1,
        }
    )

    dataframe = dataframe[
        (dataframe["Date"] >= "2011-06-01")
        & (dataframe["Date"] < "2014-06-01")
    ].copy()

    dataframe["SalesChannel"] = dataframe["OnlineOrderFlag"].map(
        {
            True: "Online",
            False: "Sales-Assisted",
        }
    )

    # Build the full 36-month x 2-channel grid before plotting.
    # When a month/channel combination is absent from SQL output, that
    # means zero orders, not missing data. Without this step Plotly
    # connects the surrounding points and visually implies activity that
    # did not occur (for example Sales-Assisted in Jun/Sep/Nov 2011).
    months = pd.date_range(
        start="2011-06-01",
        end="2014-05-01",
        freq="MS",
    )

    channel_grid = pd.MultiIndex.from_product(
        [months, ["Sales-Assisted", "Online"]],
        names=["Date", "SalesChannel"],
    ).to_frame(index=False)

    dataframe = channel_grid.merge(
        dataframe,
        on=["Date", "SalesChannel"],
        how="left",
    )

    dataframe["SalesOrders"] = (
        dataframe["SalesOrders"]
        .fillna(0)
        .astype(int)
    )

    if "TotalRevenue" in dataframe.columns:
        dataframe["TotalRevenue"] = (
            dataframe["TotalRevenue"].fillna(0)
        )

    if "AverageOrderValue" in dataframe.columns:
        dataframe["AverageOrderValue"] = (
            dataframe["AverageOrderValue"].fillna(0)
        )

    return dataframe.sort_values(
        ["Date", "SalesChannel"]
    )


def prepare_new_returning(customers):
    dataframe = pd.DataFrame(
        customers["monthly_new_vs_returning_customers"]
    ).copy()

    dataframe["Date"] = pd.to_datetime(
        {
            "year": dataframe["SalesYear"],
            "month": dataframe["SalesMonth"],
            "day": 1,
        }
    )

    return dataframe.sort_values("Date")


def prepare_repeat_purchasing(customers):
    order = [
        "1 order",
        "2-4 orders",
        "5-9 orders",
        "10+ orders",
    ]

    dataframe = pd.DataFrame(
        customers["repeat_purchasing"]
    ).copy()

    dataframe["OrderFrequencyGroup"] = pd.Categorical(
        dataframe["OrderFrequencyGroup"],
        categories=order,
        ordered=True,
    )

    return dataframe.sort_values("OrderFrequencyGroup")


def build_channel_evolution_chart(dataframe):
    figure = go.Figure()

    channel_colors = {
        "Sales-Assisted": THEME_PRIMARY,
        "Online": THEME_SECONDARY,
    }

    for channel in ["Sales-Assisted", "Online"]:
        subset = dataframe[
            dataframe["SalesChannel"] == channel
        ].copy()

        figure.add_trace(
            go.Scatter(
                x=subset["Date"],
                y=subset["SalesOrders"],
                mode="lines+markers",
                name=channel,
                line={
                    "color": channel_colors[channel],
                    "width": THEME_LINE_WIDTH,
                },
                marker={
                    "color": channel_colors[channel],
                    "size": 6,
                },
                hovertemplate=(
                    "<b>%{x|%B %Y}</b><br>"
                    + channel
                    + ": %{y:,.0f} orders"
                    + "<extra></extra>"
                ),
            )
        )

    apply_plot_theme(
        figure,
        "Monthly Order Volume by Sales Channel",
        y_title="Orders",
    )

    figure.update_xaxes(showgrid=False)
    figure.update_layout(
        legend={
            "orientation": "h",
            "yanchor": "bottom",
            "y": 1.02,
            "xanchor": "right",
            "x": 1,
            "font": {
                "family": THEME_BODY_FONT,
                "size": THEME_LEGEND_SIZE,
                "color": THEME_PLOT_TEXT,
            },
            "bgcolor": "rgba(0,0,0,0)",
        }
    )

    return figure


def build_customer_activity_chart(dataframe):
    figure = go.Figure()

    series = [
        ("NewCustomers", "New Customers", THEME_PRIMARY),
        ("ReturningCustomers", "Returning Customers", THEME_SECONDARY),
    ]

    for field, label, color in series:
        figure.add_trace(
            go.Scatter(
                x=dataframe["Date"],
                y=dataframe[field],
                mode="lines",
                name=label,
                line={
                    "color": color,
                    "width": THEME_LINE_WIDTH,
                },
                hovertemplate=(
                    "<b>%{x|%B %Y}</b><br>"
                    + label
                    + ": %{y:,.0f}"
                    + "<extra></extra>"
                ),
            )
        )

    apply_plot_theme(
        figure,
        "New vs Returning Customers",
        y_title="Customers",
    )

    figure.update_xaxes(showgrid=False)
    figure.update_layout(
        legend={
            "orientation": "h",
            "yanchor": "bottom",
            "y": 1.02,
            "xanchor": "right",
            "x": 1,
            "font": {
                "family": THEME_BODY_FONT,
                "size": THEME_LEGEND_SIZE,
                "color": THEME_PLOT_TEXT,
            },
            "bgcolor": "rgba(0,0,0,0)",
        }
    )

    return figure


def build_repeat_purchasing_chart(dataframe):
    figure = go.Figure(
        go.Bar(
            x=dataframe["OrderFrequencyGroup"].astype(str),
            y=dataframe["Customers"],
            marker={"color": THEME_TERTIARY},
            hovertemplate=(
                "<b>%{x}</b><br>"
                "Customers: %{y:,.0f}"
                "<extra></extra>"
            ),
        )
    )

    apply_plot_theme(
        figure,
        "Customer Order Frequency",
        x_title="Recorded Order Frequency",
        y_title="Customers",
    )

    figure.update_xaxes(showgrid=False)

    return figure


def build_supporting_analysis_sections(data):
    channel_data = prepare_monthly_channel_orders(
        data["sales"]
    )

    customer_activity = prepare_new_returning(
        data["customers"]
    )

    repeat_data = prepare_repeat_purchasing(
        data["customers"]
    )

    channel_html = render_section(
        "Channel Evolution",
        plot_to_html(
            build_channel_evolution_chart(channel_data)
        ),
        (
            "Monthly order volume shows when the online channel became "
            "the dominant source of transactions across the complete "
            "36-month comparison window."
        ),
    )

    customer_html = render_section(
        "Customer Development",
        plot_to_html(
            build_customer_activity_chart(customer_activity)
        ),
        (
            "New and returning customer activity provides a second view "
            "of how the sales base changed over the same comparison period."
        ),
    )

    repeat_html = render_section(
        "Repeat Purchasing",
        plot_to_html(
            build_repeat_purchasing_chart(repeat_data)
        ),
        (
            "Customer counts by recorded order frequency separate the "
            "large one-time buyer population from smaller, higher-frequency groups."
        ),
    )

    return channel_html + customer_html + repeat_html


def build_coverage_strip(findings):
    coverage = findings["data_coverage_notes"]

    items = [
        (
            f'{coverage["ProductsSold"]:,} / {SELLABLE_PRODUCTS:,}',
            "Sellable Products Sold",
        ),
        (
            f'{coverage["Salespeople"]:,}',
            "Salespeople",
        ),
        (
            f'{coverage["SalesTerritories"]:,}',
            "Sales Territories",
        ),
        (
            f'{coverage["ComparableMonths"]:,}',
            "Complete Comparison Months",
        ),
    ]

    cards = "".join(
        f"""
        <div class="coverage-item">
            <div class="coverage-value">{value}</div>
            <div class="coverage-label">{label}</div>
        </div>
        """
        for value, label in items
    )

    return render_section(
        "Data Coverage",
        f'<div class="coverage-grid">{cards}</div>',
        (
            "A compact view of the analytical scope used by the reporting layer."
        ),
    )


def build_workflow_section():
    stages = [
        ("01", "SQL Server", "AdventureWorks relational source"),
        ("02", "SQL Modules", "Domain-focused analytical queries"),
        ("03", "JSON", "Structured output contracts"),
        ("04", "Python", "Validation, shaping, and rendering"),
        ("05", "Web Report", "Interactive charts and tables"),
    ]

    stage_html = "".join(
        f"""
        <div class="workflow-stage">
            <div class="workflow-number">{number}</div>
            <div class="workflow-title">{title}</div>
            <div class="workflow-copy">{copy}</div>
        </div>
        """
        for number, title, copy in stages
    )

    return render_section(
        "Reporting Workflow",
        f'<div class="workflow-grid">{stage_html}</div>',
        (
            "The reporting pipeline keeps database logic, structured "
            "interchange, transformation, and presentation as separate stages."
        ),
    )


def load_writeup_html():
    if not WRITEUP_FILE.exists():
        return ""

    return WRITEUP_FILE.read_text(
        encoding="utf-8"
    )


# ============================================================
# 11. PAGE ASSEMBLY
# ============================================================

def build_dashboard(data):
    findings = data["findings"]

    validate_findings(findings)

    section_builders = {
        "monthly_revenue":
            build_monthly_revenue_section,

        "channel_performance":
            build_channel_section,

        "product_categories":
            build_product_section,

        "territories":
            build_territory_section,

        "salespeople":
            build_salesperson_section,

        "top_products":
            build_top_products_section,

        "customer_concentration":
            build_customer_concentration_section,
    }

    sections = []

    for section_name in DASHBOARD_CONFIG["sections"]:
        builder = section_builders.get(section_name)

        if builder is None:
            continue

        sections.append(
            builder(findings)
        )

    kpi_html = render_kpi_cards(
        findings["executive_kpis"],
        DASHBOARD_CONFIG["kpis"],
    )

    coverage = findings["data_coverage_notes"]

    supporting_sections = (
        build_supporting_analysis_sections(data)
        + build_coverage_strip(findings)
        + build_workflow_section()
    )

    writeup_html = load_writeup_html()

    return f"""
<!DOCTYPE html>
<html lang="en">

<head>

    <meta charset="UTF-8">

    <meta
        name="viewport"
        content="width=device-width, initial-scale=1.0"
    >

    <title>{PROJECT_TITLE}</title>

    <link
        rel="preconnect"
        href="https://fonts.googleapis.com"
    >

    <link
        rel="preconnect"
        href="https://fonts.gstatic.com"
        crossorigin
    >

    <link
        href="https://fonts.googleapis.com/css2?family=Archivo+Black&family=Montserrat:wght@400;500;600;700&display=swap"
        rel="stylesheet"
    >

    <script
        src="https://cdn.plot.ly/plotly-2.35.2.min.js">
    </script>

    <style>

        :root {{
            --field: #041F2C;
            --blue: #08415C;
            --plum: #511730;
            --brick: #8E443D;
            --salmon: #F7A399;
            --sand: #E0D68A;
            --plate: #F4F0E6;
            --moss: #2C5E4F;
            --rule: rgba(247,163,153,.24);
            --accent-copy: #F9DDD7;
            --maxw: 1140px;
        }}

        * {{
            box-sizing: border-box;
        }}

        html {{
            background: var(--field);
            scroll-behavior: smooth;
        }}

        body {{
            margin: 0;
            font-family: "{THEME_BODY_FONT}", system-ui, sans-serif;
            background: var(--field);
            color: var(--salmon);
            font-size: 17px;
            line-height: 1.65;
            -webkit-font-smoothing: antialiased;
        }}

        .page-shell {{
            max-width: var(--maxw);
            margin: 0 auto;
            padding: 0 24px 64px;
        }}

        .hero {{
            margin-left: calc(50% - 50vw);
            margin-right: calc(50% - 50vw);
            margin-bottom: 0;
            padding: 76px max(24px, calc((100vw - var(--maxw)) / 2 + 24px)) 68px;
            background: var(--brick);
        }}

        .hero h1 {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            font-size: clamp(34px, 6.6vw, 74px);
            line-height: .96;
            letter-spacing: -.02em;
            text-transform: uppercase;
            color: var(--sand);
            margin: 0 0 26px;
            max-width: 13ch;
        }}

        .hero p {{
            margin: 0;
            max-width: 44ch;
            color: var(--accent-copy);
            font-size: clamp(17px, 2.2vw, 24px);
            font-weight: 600;
            line-height: 1.45;
        }}

        .kpi-grid {{
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 18px;
            padding: 44px 0 34px;
            border-bottom: 1px solid var(--rule);
        }}

        .kpi-card {{
            background: rgba(224,214,138,.055);
            border: 0;
            border-top: 3px solid var(--brick);
            border-radius: 0;
            padding: 20px;
            cursor: default;
        }}

        .kpi-card:nth-child(2) {{
            border-top-color: var(--sand);
        }}

        .kpi-card:nth-child(3) {{
            border-top-color: var(--salmon);
        }}

        .kpi-card:nth-child(4) {{
            border-top-color: var(--moss);
        }}

        .kpi-label {{
            font-size: 12px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: .14em;
            color: var(--salmon);
            margin-bottom: 9px;
        }}

        .kpi-value {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            font-size: clamp(1.45rem, 3vw, 2.25rem);
            letter-spacing: -.02em;
            color: var(--sand);
        }}

        .dashboard-section {{
            background: transparent;
            border: 0;
            border-bottom: 1px solid var(--rule);
            border-radius: 0;
            padding: 58px 0;
            margin: 0;
            box-shadow: none;
        }}

        .section-header {{
            margin-bottom: 26px;
            border-left: 0;
            padding-left: 0;
        }}

        .section-header::after {{
            content: "";
            display: block;
            width: 64px;
            height: 4px;
            border-radius: 999px;
            background: var(--brick);
            margin-top: 14px;
        }}

        .section-header h2 {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            margin: 0 0 10px;
            font-size: clamp(24px, 3.6vw, 38px);
            line-height: 1.05;
            letter-spacing: -.015em;
            text-transform: uppercase;
            color: var(--sand);
        }}

        .section-description {{
            margin: 0;
            max-width: 64ch;
            color: var(--salmon);
            line-height: 1.6;
        }}

        .split-layout {{
            display: grid;
            grid-template-columns: minmax(0, 1.05fr) minmax(0, .95fr);
            gap: 28px;
            align-items: start;
        }}

        .chart-panel,
        .table-panel {{
            min-width: 0;
        }}

        .plotly-graph-div {{
            background: rgba(255,255,255,.050) !important;
            border-radius: 6px;
        }}

        .table-wrapper {{
            width: 100%;
            overflow-x: visible;
            border-top: 1px solid var(--rule);
        }}

        .data-table {{
            width: 100%;
            table-layout: fixed;
            border-collapse: collapse;
            font-size: .80rem;
            color: var(--salmon);
        }}

        .data-table th {{
            text-align: left;
            padding: 10px 6px;
            border-bottom: 2px solid var(--brick);
            color: var(--sand);
            font-weight: 700;
            white-space: normal;
            overflow-wrap: anywhere;
        }}

        .data-table td {{
            padding: 9px 6px;
            border-bottom: 1px solid var(--rule);
            white-space: normal;
            overflow-wrap: anywhere;
        }}

        .data-table tbody tr:hover {{
            background: rgba(247,163,153,.07);
        }}

        .channel-tables {{
            display: grid;
            gap: 28px;
        }}

        .channel-table-title {{
            margin: 0 0 8px;
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            font-size: .9rem;
            letter-spacing: .055em;
            text-transform: uppercase;
            color: var(--sand);
        }}

        .channel-tables .table-wrapper {{
            overflow-x: visible;
        }}

        .channel-tables .data-table {{
            font-size: .82rem;
        }}

        .channel-tables .data-table th,
        .channel-tables .data-table td {{
            white-space: normal;
            padding-left: 8px;
            padding-right: 8px;
        }}

        .compact-table-stack {{
            display: grid;
            gap: 28px;
        }}

        .compact-table-stack .table-wrapper {{
            overflow-x: visible;
        }}

        .compact-table-stack .data-table {{
            table-layout: fixed;
            font-size: .80rem;
        }}

        .compact-table-stack .data-table th,
        .compact-table-stack .data-table td {{
            white-space: normal;
            padding-left: 7px;
            padding-right: 7px;
        }}

        .compact-table-stack .data-table th:first-child,
        .compact-table-stack .data-table td:first-child {{
            width: 48%;
        }}

        .dense-table .data-table {{
            font-size: .76rem;
        }}

        .dense-table .data-table th,
        .dense-table .data-table td {{
            padding-left: 5px;
            padding-right: 5px;
        }}

        .dense-table .data-table th:first-child,
        .dense-table .data-table td:first-child {{
            width: 36%;
        }}

        .dense-table .data-table th:nth-child(2),
        .dense-table .data-table td:nth-child(2) {{
            width: 27%;
        }}

        .concentration-grid {{
            display: grid;
            grid-template-columns: repeat(3, minmax(0, 1fr));
            gap: 18px;
        }}

        .mini-kpi {{
            padding: 22px;
            border: 1px solid var(--rule);
            border-radius: 6px;
            text-align: center;
            background: rgba(255,255,255,.015);
        }}

        .mini-kpi-value {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            font-size: 2.1rem;
            margin-bottom: 6px;
            color: var(--sand);
        }}

        .mini-kpi-label {{
            color: var(--salmon);
            font-size: .9rem;
        }}

        .coverage-grid {{
            display: grid;
            grid-template-columns: repeat(4, minmax(0, 1fr));
            gap: 14px;
        }}

        .coverage-item {{
            min-width: 0;
            padding: 20px 18px;
            background: rgba(224,214,138,.055);
            border-top: 3px solid var(--brick);
        }}

        .coverage-value {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            color: var(--sand);
            font-size: clamp(1.35rem, 2.5vw, 2rem);
            line-height: 1.05;
            margin-bottom: 8px;
        }}

        .coverage-label {{
            color: var(--salmon);
            font-size: .78rem;
            font-weight: 700;
            line-height: 1.35;
            text-transform: uppercase;
            letter-spacing: .06em;
        }}

        .workflow-grid {{
            display: grid;
            grid-template-columns: repeat(5, minmax(0, 1fr));
            gap: 12px;
            align-items: stretch;
        }}

        .workflow-stage {{
            position: relative;
            min-width: 0;
            padding: 20px 16px 18px;
            background: rgba(255,255,255,.050);
            border-top: 3px solid var(--sand);
        }}

        .workflow-stage:not(:last-child)::after {{
            content: "→";
            position: absolute;
            right: -10px;
            top: 50%;
            transform: translateY(-50%);
            z-index: 2;
            color: var(--salmon);
            font-weight: 700;
            font-size: 1.15rem;
        }}

        .workflow-number {{
            color: var(--brick);
            font-size: .72rem;
            font-weight: 700;
            letter-spacing: .12em;
            margin-bottom: 8px;
        }}

        .workflow-title {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            color: var(--sand);
            font-size: .98rem;
            line-height: 1.1;
            margin-bottom: 8px;
        }}

        .workflow-copy {{
            color: var(--salmon);
            font-size: .76rem;
            line-height: 1.45;
        }}

        .writeup-section {{
            max-width: 780px;
            margin: 0 auto;
            padding: 58px 0;
            border-bottom: 1px solid var(--rule);
        }}

        .writeup-section h2 {{
            font-family: "{THEME_TITLE_FONT}", sans-serif;
            color: var(--sand);
            text-transform: uppercase;
            font-size: clamp(24px, 3.6vw, 38px);
            line-height: 1.05;
            margin: 0 0 24px;
        }}

        .writeup-section h3 {{
            color: var(--sand);
            margin: 32px 0 12px;
            font-size: 1.15rem;
        }}

        .writeup-section p {{
            margin: 0 0 1.15em;
            color: var(--salmon);
        }}

        .writeup-section strong {{
            color: var(--sand);
        }}

        .footer {{
            padding: 44px 0 10px;
            color: var(--salmon);
            font-size: .82rem;
            line-height: 1.65;
        }}

        @media (max-width: 1000px) {{
            .kpi-grid {{
                grid-template-columns: repeat(2, minmax(0, 1fr));
            }}

            .split-layout {{
                grid-template-columns: 1fr;
            }}

            .coverage-grid {{
                grid-template-columns: repeat(2, minmax(0, 1fr));
            }}

            .workflow-grid {{
                grid-template-columns: 1fr;
            }}

            .workflow-stage:not(:last-child)::after {{
                content: "↓";
                right: 50%;
                top: auto;
                bottom: -18px;
                transform: translateX(50%);
            }}
        }}

        @media (max-width: 600px) {{
            .table-wrapper {{
                overflow-x: auto;
            }}

            .data-table {{
                min-width: 520px;
            }}

            .channel-tables .data-table,
            .compact-table-stack .data-table {{
                min-width: 0;
            }}

            .page-shell {{
                padding: 0 16px 42px;
            }}

            .hero {{
                padding-top: 52px;
                padding-bottom: 46px;
            }}

            .kpi-grid {{
                grid-template-columns: 1fr 1fr;
                gap: 10px;
            }}

            .kpi-card {{
                padding: 15px;
            }}

            .dashboard-section {{
                padding: 46px 0;
            }}
        }}

    </style>

</head>

<body>

    <main class="page-shell">

        <header class="hero">

            <h1>
                {PROJECT_TITLE}
            </h1>

            <p>
                {DASHBOARD_CONFIG["subtitle"]}
            </p>

        </header>

        <div class="kpi-grid">
            {kpi_html}
        </div>

        {''.join(sections)}

        {supporting_sections}

        {writeup_html}

        <footer class="footer">

            Source data:
            AdventureWorks2022.

            Comparable monthly analysis:
            {coverage["ComparablePeriodStart"]}
            through
            {coverage["ComparablePeriodEnd"]}
            ({coverage["ComparableMonths"]} complete months).

            <br><br>

            This page was generated from structured SQL output
            using a reusable Python reporting layer.

        </footer>

    </main>

</body>

</html>
"""


# ============================================================
# 12. MAIN
# ============================================================

def main():
    print("Loading AdventureWorks JSON data...")

    data = load_project_data()

    print("Building themed configurable dashboard...")

    html = build_dashboard(data)

    output_path = OUTPUT_FILE

    output_path.write_text(
        html,
        encoding="utf-8",
    )

    print()
    print("Dashboard created successfully.")
    print(f"Output: {output_path.resolve()}")
    print()


if __name__ == "__main__":
    main()