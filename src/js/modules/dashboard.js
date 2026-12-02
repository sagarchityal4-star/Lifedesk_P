/**
 * LifeDesk - Dashboard Module
 * Derives live metrics and alerts from actual user records
 */
import { getCachedExpenses, openExpenseModal } from './expenses.js';
import { getCachedAssets, openAssetModal } from './assets.js';
import { getCachedDocuments, openDocumentModal } from './documents.js';
import { getCachedBills, openBillModal } from './bills.js';
import { getCachedReminders, openReminderModal } from './reminders.js';
import { renderExpenseCategoryChart, renderMonthlyTrendChart } from '../charts/dashboardCharts.js';
import { formatCurrency, formatDate, daysFromToday, escapeHtml } from '../utils/formatters.js';
import { navigateTo } from '../router.js';

export function updateDashboard() {
  const expenses = getCachedExpenses();
  const assets = getCachedAssets();
  const documents = getCachedDocuments();
  const bills = getCachedBills();
  const reminders = getCachedReminders();

  // 1. Calculate Monthly Expense, Total Expense & Total Income
  const now = new Date();
  const currentMonth = now.toISOString().substring(0, 7); // 'YYYY-MM'
  const dayOfMonth = Math.max(1, now.getDate());
  let monthExpense = 0;
  let monthIncome = 0;
  let totalExpense = 0;
  let totalIncome = 0;
  const expenseCategories = new Set();

  expenses.forEach(item => {
    const amt = Number(item.amount) || 0;
    if (item.type === 'Income') {
      totalIncome += amt;
      if (item.expense_date && item.expense_date.startsWith(currentMonth)) {
        monthIncome += amt;
      }
    } else {
      totalExpense += amt;
      if (item.category) expenseCategories.add(item.category);
      if (item.expense_date && item.expense_date.startsWith(currentMonth)) {
        monthExpense += amt;
      }
    }
  });

  const statMonthlyExpense = document.getElementById('stat-monthly-expense');
  if (statMonthlyExpense) {
    statMonthlyExpense.textContent = formatCurrency(monthExpense);
  }

  const statMonthlySub = document.getElementById('stat-monthly-expense-sub');
  const statMonthlyBar = document.getElementById('stat-monthly-expense-bar');
  if (statMonthlySub) {
    if (monthExpense > 0) {
      const dailyAvg = monthExpense / dayOfMonth;
      statMonthlySub.textContent = `Daily avg: ${formatCurrency(dailyAvg)} • Total: ${formatCurrency(totalExpense)}`;
    } else {
      statMonthlySub.textContent = `Total tracked: ${formatCurrency(totalExpense)} • Income: ${formatCurrency(totalIncome)}`;
    }
  }
  if (statMonthlyBar) {
    const ratio = totalIncome > 0 ? Math.min(100, Math.round(((monthExpense || totalExpense) / totalIncome) * 100)) : (totalExpense > 0 ? 60 : 0);
    statMonthlyBar.style.width = `${ratio}%`;
  }

  // 2. Calculate Total Asset Value & Top Asset Share
  let totalAssetVal = 0;
  let topAsset = null;
  assets.forEach(a => {
    const price = Number(a.purchase_price) || 0;
    totalAssetVal += price;
    if (!topAsset || price > (Number(topAsset.purchase_price) || 0)) {
      topAsset = a;
    }
  });

  const statTotalAssets = document.getElementById('stat-total-assets');
  if (statTotalAssets) {
    statTotalAssets.textContent = `${formatCurrency(totalAssetVal)} (${assets.length})`;
  }
  const statAssetsSub = document.getElementById('stat-total-assets-sub');
  if (statAssetsSub) {
    if (topAsset && totalAssetVal > 0) {
      const topPct = Math.round(((Number(topAsset.purchase_price) || 0) / totalAssetVal) * 100);
      statAssetsSub.textContent = `Top: ${topAsset.asset_name} (${topPct}%)`;
    } else {
      statAssetsSub.textContent = 'No assets registered yet';
    }
  }

  // 3. Pending Bills & Overdue Count
  let pendingBillCount = 0;
  let pendingBillAmount = 0;
  let overdueBillsCount = 0;
  const upcomingBills = [];

  bills.forEach(b => {
    if (b.status !== 'Paid') {
      pendingBillCount++;
      pendingBillAmount += Number(b.amount) || 0;
      const days = daysFromToday(b.due_date);
      if (days !== null && days < 0) overdueBillsCount++;
      upcomingBills.push(b);
    }
  });

  const statPendingBills = document.getElementById('stat-pending-bills');
  if (statPendingBills) {
    statPendingBills.textContent = `${formatCurrency(pendingBillAmount)} (${pendingBillCount})`;
  }
  const statBillsSub = document.getElementById('stat-pending-bills-sub');
  if (statBillsSub) {
    if (pendingBillCount === 0) {
      statBillsSub.textContent = 'All bills settled';
    } else if (overdueBillsCount > 0) {
      statBillsSub.innerHTML = `<span class="text-danger font-semibold">${overdueBillsCount} overdue</span> • ${pendingBillCount - overdueBillsCount} upcoming`;
    } else {
      statBillsSub.textContent = `${pendingBillCount} upcoming due`;
    }
  }

  // 4. Pending / Overdue Reminders & Priority Breakdown
  let pendingReminders = 0;
  let highPriorityCount = 0;
  const upcomingRemindersList = [];

  reminders.forEach(r => {
    if (r.status !== 'Completed') {
      pendingReminders++;
      if (r.priority === 'High') highPriorityCount++;
      upcomingRemindersList.push(r);
    }
  });

  const statPendingReminders = document.getElementById('stat-pending-reminders');
  if (statPendingReminders) {
    statPendingReminders.textContent = `${pendingReminders} Task${pendingReminders === 1 ? '' : 's'}`;
  }
  const statRemindersSub = document.getElementById('stat-pending-reminders-sub');
  if (statRemindersSub) {
    if (pendingReminders === 0) {
      statRemindersSub.textContent = 'All tasks completed';
    } else {
      const normalCount = pendingReminders - highPriorityCount;
      statRemindersSub.innerHTML = highPriorityCount > 0
        ? `<span class="text-danger font-semibold">${highPriorityCount} High</span> • ${normalCount} Normal`
        : `${normalCount} Normal priority`;
    }
  }

  // 5. Expiring Documents (Within 30 days or already expired)
  const expiringDocs = [];
  let expiredDocsCount = 0;
  documents.forEach(d => {
    const days = daysFromToday(d.expiry_date);
    if (days !== null && days <= 30) {
      if (days < 0) expiredDocsCount++;
      expiringDocs.push({ ...d, days });
    }
  });

  const statExpiringDocs = document.getElementById('stat-expiring-docs');
  if (statExpiringDocs) {
    statExpiringDocs.textContent = `${expiringDocs.length} Document${expiringDocs.length === 1 ? '' : 's'}`;
  }
  const statDocsSub = document.getElementById('stat-expiring-docs-sub');
  if (statDocsSub) {
    if (expiringDocs.length === 0) {
      statDocsSub.textContent = 'All documents valid';
    } else {
      const soonCount = expiringDocs.length - expiredDocsCount;
      statDocsSub.innerHTML = `${expiredDocsCount > 0 ? `<span class="text-danger font-semibold">${expiredDocsCount} Expired</span>` : '0 Expired'} • ${soonCount} Soon`;
    }
  }

  // 6. Top Command Bar Summary Pills & Chart Header Badges
  const summaryNet = document.getElementById('dash-summary-net');
  const summaryDues = document.getElementById('dash-summary-dues');
  const summaryUrgent = document.getElementById('dash-summary-urgent');

  if (summaryNet) {
    const net = totalIncome - totalExpense;
    summaryNet.textContent = formatCurrency(net);
    summaryNet.className = `dash-pill-value tabular-nums ${net >= 0 ? 'text-success' : 'text-danger'}`;
  }
  if (summaryDues) {
    summaryDues.textContent = formatCurrency(pendingBillAmount);
  }
  if (summaryUrgent) {
    const urgentTotal = overdueBillsCount + expiredDocsCount + highPriorityCount;
    summaryUrgent.textContent = `${urgentTotal} Item${urgentTotal === 1 ? '' : 's'}`;
  }

  const catBadge = document.getElementById('dash-chart-cat-badge');
  if (catBadge) {
    catBadge.textContent = `${expenseCategories.size} Categor${expenseCategories.size === 1 ? 'y' : 'ies'}`;
  }

  // Update Operational Card Count Badges
  const billsBadge = document.getElementById('badge-due-bills-count');
  const docsBadge = document.getElementById('badge-expiring-docs-count');
  const remBadge = document.getElementById('badge-pending-reminders-count');
  if (billsBadge) billsBadge.textContent = upcomingBills.length;
  if (docsBadge) docsBadge.textContent = expiringDocs.length;
  if (remBadge) remBadge.textContent = upcomingRemindersList.length;

  // Render Upcoming Attention Lists on Dashboard
  renderDashboardUpcomingLists(upcomingBills, expiringDocs, upcomingRemindersList);

  // Render Charts
  renderExpenseCategoryChart('chart-expense-category', expenses);
  renderMonthlyTrendChart('chart-monthly-trend', expenses);
}

function renderDashboardUpcomingLists(bills, docs, reminders) {
  // Due Bills
  const billsContainer = document.getElementById('dashboard-due-bills');
  if (billsContainer) {
    if (bills.length === 0) {
      billsContainer.innerHTML = '<div class="text-muted text-center py-2" style="font-size: 0.85rem;">All bills are settled! 🎉</div>';
    } else {
      billsContainer.innerHTML = bills.slice(0, 4).map(b => {
        const days = daysFromToday(b.due_date);
        const isOverdue = days !== null && days < 0;
        const isUrgent = days !== null && days <= 2;
        const statusPill = isOverdue
          ? `<span class="badge badge-danger">${Math.abs(days)}d overdue</span>`
          : days === 0
            ? `<span class="badge badge-danger">Due today</span>`
            : `<span class="badge badge-warning">in ${days}d</span>`;

        return `
          <div class="dash-item-row ${isUrgent ? 'urgent' : ''}">
            <div class="dash-item-left">
              <div class="dash-item-icon">🧾</div>
              <div class="dash-item-meta">
                <div class="due-item-title">${escapeHtml(b.bill_name)}</div>
                <div class="due-item-subtitle">${escapeHtml(b.category || 'Utilities')} &bull; Due ${formatDate(b.due_date)}</div>
              </div>
            </div>
            <div class="dash-item-right">
              ${statusPill}
              <strong class="dash-item-amount tabular-nums ${isUrgent ? 'text-danger' : ''}">${formatCurrency(b.amount)}</strong>
            </div>
          </div>
        `;
      }).join('');
    }
  }

  // Expiring Documents
  const docsContainer = document.getElementById('dashboard-expiring-docs');
  if (docsContainer) {
    if (docs.length === 0) {
      docsContainer.innerHTML = '<div class="text-muted text-center py-2" style="font-size: 0.85rem;">No document expiries soon. 👍</div>';
    } else {
      docsContainer.innerHTML = docs.slice(0, 4).map(d => {
        const isExpired = d.days < 0;
        return `
          <div class="dash-item-row ${isExpired ? 'urgent' : 'warning'}">
            <div class="dash-item-left">
              <div class="dash-item-icon">${isExpired ? '⚠️' : '📄'}</div>
              <div class="dash-item-meta">
                <div class="due-item-title">${escapeHtml(d.document_name)}</div>
                <div class="due-item-subtitle">${escapeHtml(d.category)} &bull; ${isExpired ? 'Expired ' + Math.abs(d.days) + 'd ago' : 'Expires in ' + d.days + 'd'}</div>
              </div>
            </div>
            <div class="dash-item-right">
              <span class="badge ${isExpired ? 'badge-danger' : 'badge-warning'}">${isExpired ? 'Expired' : 'Soon'}</span>
            </div>
          </div>
        `;
      }).join('');
    }
  }

  // Pending Reminders
  const remindersContainer = document.getElementById('dashboard-pending-reminders');
  if (remindersContainer) {
    if (reminders.length === 0) {
      remindersContainer.innerHTML = '<div class="text-muted text-center py-2" style="font-size: 0.85rem;">No tasks pending! 🚀</div>';
    } else {
      remindersContainer.innerHTML = reminders.slice(0, 4).map(r => {
        const days = daysFromToday(r.due_date);
        const isOverdue = days !== null && days < 0;
        const prioBadgeClass = r.priority === 'High' ? 'badge-danger' : r.priority === 'Low' ? 'badge-neutral' : 'badge-info';
        return `
          <div class="dash-item-row ${isOverdue ? 'urgent' : ''}">
            <div class="dash-item-left">
              <div class="dash-item-icon">⏰</div>
              <div class="dash-item-meta">
                <div class="due-item-title">${escapeHtml(r.title)}</div>
                <div class="due-item-subtitle">Due: ${formatDate(r.due_date)}${isOverdue ? ` (${Math.abs(days)}d overdue)` : ''}</div>
              </div>
            </div>
            <div class="dash-item-right">
              <span class="badge ${prioBadgeClass}">${escapeHtml(r.priority)}</span>
            </div>
          </div>
        `;
      }).join('');
    }
  }
}

export function setupDashboardUI() {
  // Bind metric cards to open respective module
  document.querySelectorAll('[data-goto]').forEach(card => {
    card.addEventListener('click', () => {
      const target = card.dataset.goto;
      if (target) navigateTo(target);
    });
  });

  // Quick Action Buttons
  const btnQuickExpense = document.getElementById('btn-quick-expense');
  if (btnQuickExpense) {
    btnQuickExpense.addEventListener('click', () => openExpenseModal());
  }

  const btnQuickAsset = document.getElementById('btn-quick-asset');
  if (btnQuickAsset) {
    btnQuickAsset.addEventListener('click', () => openAssetModal());
  }

  const btnQuickDoc = document.getElementById('btn-quick-doc');
  if (btnQuickDoc) {
    btnQuickDoc.addEventListener('click', () => openDocumentModal());
  }

  const btnQuickBill = document.getElementById('btn-quick-bill');
  if (btnQuickBill) {
    btnQuickBill.addEventListener('click', () => openBillModal());
  }

  const btnQuickReminder = document.getElementById('btn-quick-reminder');
  if (btnQuickReminder) {
    btnQuickReminder.addEventListener('click', () => openReminderModal());
  }
}
