/**
 * LifeDesk - Interactive Chart.js Visualizations
 * Provides clean, responsive charts for Dashboard and Reports views
 */
import { Chart, registerables } from 'chart.js';
import { formatCurrency } from '../utils/formatters.js';

// Register all built-in Chart.js components
Chart.register(...registerables);

let expenseCatChartInstance = null;
let monthlyTrendChartInstance = null;
let assetCatChartInstance = null;

const CHART_COLORS = [
  '#4f46e5', '#0ea5e9', '#10b981', '#f59e0b', '#ec4899',
  '#8b5cf6', '#14b8a6', '#f97316', '#64748b', '#06b6d4'
];

function formatCompactINR(value) {
  const num = Number(value) || 0;
  if (num === 0) return '₹0';
  if (Math.abs(num) >= 100000) {
    const lakhs = num / 100000;
    return `₹${Number.isInteger(lakhs) ? lakhs : lakhs.toFixed(1)}L`;
  }
  if (Math.abs(num) >= 1000) {
    const k = num / 1000;
    return `₹${Number.isInteger(k) ? k : k.toFixed(1)}k`;
  }
  return `₹${num}`;
}

/**
 * Custom Chart.js plugin to draw center metric callout inside Doughnut hole
 */
const donutCenterTextPlugin = {
  id: 'donutCenterText',
  afterDraw(chart) {
    if (chart.config.type !== 'doughnut' || !chart.options.plugins?.donutCenterText) return;
    const { ctx, chartArea } = chart;
    if (!chartArea) return;

    const { totalLabel, subLabel } = chart.options.plugins.donutCenterText;
    const centerX = (chartArea.left + chartArea.right) / 2;
    const centerY = (chartArea.top + chartArea.bottom) / 2;

    ctx.save();
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';

    ctx.font = "600 11px 'Inter', sans-serif";
    ctx.fillStyle = '#64748b';
    ctx.fillText(subLabel || 'Total Spent', centerX, centerY - 11);

    ctx.font = "700 16px 'Plus Jakarta Sans', 'Inter', sans-serif";
    ctx.fillStyle = '#0f172a';
    ctx.fillText(totalLabel || '₹0', centerX, centerY + 9);
    ctx.restore();
  }
};

/**
 * Render Doughnut chart showing spending distribution by category
 */
export function renderExpenseCategoryChart(canvasId, expenses) {
  const canvas = document.getElementById(canvasId);
  if (!canvas) return;

  if (expenseCatChartInstance) {
    expenseCatChartInstance.destroy();
    expenseCatChartInstance = null;
  }

  // Filter only 'Expense' types
  const expenseItems = (expenses || []).filter(e => e.type !== 'Income');

  if (expenseItems.length === 0) {
    showChartEmptyState(canvas, 'No expense records yet to visualize.');
    return;
  }
  clearChartEmptyState(canvas);

  // Group amounts by category
  const categoryTotals = {};
  let grandTotal = 0;
  expenseItems.forEach(item => {
    const cat = item.category || 'Other';
    const amt = Number(item.amount) || 0;
    categoryTotals[cat] = (categoryTotals[cat] || 0) + amt;
    grandTotal += amt;
  });

  const sortedEntries = Object.entries(categoryTotals).sort((a, b) => b[1] - a[1]);
  const labels = sortedEntries.map(e => e[0]);
  const data = sortedEntries.map(e => e[1]);

  expenseCatChartInstance = new Chart(canvas, {
    type: 'doughnut',
    plugins: [donutCenterTextPlugin],
    data: {
      labels,
      datasets: [{
        data,
        backgroundColor: CHART_COLORS.slice(0, labels.length),
        borderWidth: 2,
        borderColor: '#ffffff',
        borderRadius: 6,
        spacing: 2,
        hoverOffset: 8
      }]
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      cutout: '68%',
      plugins: {
        donutCenterText: {
          totalLabel: formatCompactINR(grandTotal),
          subLabel: `${labels.length} Categories`
        },
        legend: {
          position: 'bottom',
          labels: {
            usePointStyle: true,
            pointStyle: 'circle',
            boxWidth: 8,
            padding: 16,
            font: { family: 'Inter', size: 12, weight: '500' },
            color: '#334155'
          }
        },
        tooltip: {
          backgroundColor: '#0f172a',
          padding: 12,
          cornerRadius: 10,
          titleFont: { family: 'Inter', size: 12, weight: '600' },
          bodyFont: { family: 'Inter', size: 12 },
          callbacks: {
            label: function(context) {
              const label = context.label || '';
              const value = context.parsed || 0;
              const total = context.dataset.data.reduce((a, b) => a + b, 0);
              const pct = total > 0 ? ((value / total) * 100).toFixed(1) : 0;
              return ` ${label}: ${formatCurrency(value)} (${pct}%)`;
            }
          }
        }
      }
    }
  });
}

/**
 * Render Bar chart comparing Monthly Spending vs Income
 */
export function renderMonthlyTrendChart(canvasId, expenses) {
  const canvas = document.getElementById(canvasId);
  if (!canvas) return;

  if (monthlyTrendChartInstance) {
    monthlyTrendChartInstance.destroy();
    monthlyTrendChartInstance = null;
  }

  if (!expenses || expenses.length === 0) {
    showChartEmptyState(canvas, 'No transaction data available.');
    return;
  }
  clearChartEmptyState(canvas);

  // Group by Year-Month (e.g. '2026-10')
  const monthlyData = {};

  expenses.forEach(item => {
    if (!item.expense_date) return;
    const monthKey = item.expense_date.substring(0, 7); // 'YYYY-MM'
    if (!monthlyData[monthKey]) {
      monthlyData[monthKey] = { expense: 0, income: 0 };
    }
    const amt = Number(item.amount) || 0;
    if (item.type === 'Income') {
      monthlyData[monthKey].income += amt;
    } else {
      monthlyData[monthKey].expense += amt;
    }
  });

  const sortedMonths = Object.keys(monthlyData).sort();
  const displayLabels = sortedMonths.map(m => {
    const [year, month] = m.split('-');
    const date = new Date(year, parseInt(month) - 1, 1);
    return date.toLocaleDateString('en-IN', { month: 'short', year: 'numeric' });
  });

  const expenseValues = sortedMonths.map(m => monthlyData[m].expense);
  const incomeValues = sortedMonths.map(m => monthlyData[m].income);

  monthlyTrendChartInstance = new Chart(canvas, {
    type: 'bar',
    data: {
      labels: displayLabels,
      datasets: [
        {
          label: 'Income',
          data: incomeValues,
          backgroundColor: '#10b981',
          borderRadius: 6,
          borderSkipped: false,
          barPercentage: 0.62,
          categoryPercentage: 0.72
        },
        {
          label: 'Expenses',
          data: expenseValues,
          backgroundColor: '#f43f5e',
          borderRadius: 6,
          borderSkipped: false,
          barPercentage: 0.62,
          categoryPercentage: 0.72
        }
      ]
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      interaction: {
        mode: 'index',
        intersect: false
      },
      scales: {
        y: {
          beginAtZero: true,
          border: { display: false },
          ticks: {
            maxTicksLimit: 6,
            padding: 8,
            font: { family: 'Inter', size: 11 },
            color: '#64748b',
            callback: value => formatCompactINR(value)
          },
          grid: { color: '#f1f5f9' }
        },
        x: {
          border: { display: false },
          grid: { display: false },
          ticks: {
            font: { family: 'Inter', size: 11, weight: '500' },
            color: '#475569'
          }
        }
      },
      plugins: {
        legend: {
          position: 'top',
          align: 'end',
          labels: {
            usePointStyle: true,
            pointStyle: 'circle',
            boxWidth: 8,
            padding: 14,
            font: { family: 'Inter', size: 12, weight: '500' },
            color: '#334155'
          }
        },
        tooltip: {
          backgroundColor: '#0f172a',
          padding: 12,
          cornerRadius: 10,
          titleFont: { family: 'Inter', size: 12, weight: '600' },
          bodyFont: { family: 'Inter', size: 12 },
          footerFont: { family: 'Inter', size: 12, weight: '600' },
          callbacks: {
            label: function(context) {
              return ` ${context.dataset.label}: ${formatCurrency(context.parsed.y)}`;
            },
            afterBody: function(items) {
              if (!items || items.length === 0) return '';
              const idx = items[0].dataIndex;
              const net = (incomeValues[idx] || 0) - (expenseValues[idx] || 0);
              return `\n Net Savings: ${formatCurrency(net)}`;
            }
          }
        }
      }
    }
  });
}

/**
 * Render Bar/Pie chart of Assets distribution by category
 */
export function renderAssetCategoryChart(canvasId, assets) {
  const canvas = document.getElementById(canvasId);
  if (!canvas) return;

  if (assetCatChartInstance) {
    assetCatChartInstance.destroy();
    assetCatChartInstance = null;
  }

  if (!assets || assets.length === 0) {
    showChartEmptyState(canvas, 'No asset records registered yet.');
    return;
  }
  clearChartEmptyState(canvas);

  const catVal = {};
  assets.forEach(a => {
    const cat = a.category || 'General';
    const val = Number(a.purchase_price) || 0;
    catVal[cat] = (catVal[cat] || 0) + val;
  });

  const labels = Object.keys(catVal);
  const data = Object.values(catVal);

  assetCatChartInstance = new Chart(canvas, {
    type: 'pie',
    data: {
      labels,
      datasets: [{
        data,
        backgroundColor: CHART_COLORS.slice(0, labels.length),
        borderWidth: 2,
        borderColor: '#ffffff'
      }]
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: { position: 'bottom', labels: { boxWidth: 12, padding: 12 } },
        tooltip: {
          callbacks: {
            label: context => ` ${context.label}: ${formatCurrency(context.parsed)}`
          }
        }
      }
    }
  });
}

function showChartEmptyState(canvas, message) {
  const parent = canvas.parentElement;
  let emptyMsg = parent.querySelector('.chart-empty-placeholder');
  if (!emptyMsg) {
    emptyMsg = document.createElement('div');
    emptyMsg.className = 'chart-empty-placeholder text-center text-muted font-medium';
    emptyMsg.style.display = 'flex';
    emptyMsg.style.alignItems = 'center';
    emptyMsg.style.justifyContent = 'center';
    emptyMsg.style.height = '100%';
    emptyMsg.style.minHeight = '200px';
    parent.appendChild(emptyMsg);
  }
  emptyMsg.textContent = message;
  emptyMsg.style.display = 'flex';
  canvas.style.display = 'none';
}

function clearChartEmptyState(canvas) {
  const parent = canvas.parentElement;
  const emptyMsg = parent.querySelector('.chart-empty-placeholder');
  if (emptyMsg) {
    emptyMsg.style.display = 'none';
  }
  canvas.style.display = 'block';
}
