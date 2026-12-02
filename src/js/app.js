/**
 * LifeDesk - Main Application Controller
 * Bootstraps modules, manages global authentication states, and sets up event listeners
 */
import { initAuth, onAuthChange, getCurrentUser, getCurrentProfile } from './auth/authService.js';
import { setupAuthUI } from './auth/authUI.js';
import { setupRouter, navigateTo, onViewChange } from './router.js';
import { setupExpensesUI, fetchExpenses, setOnExpensesChanged, getCachedExpenses } from './modules/expenses.js';
import { setupAssetsUI, fetchAssets, setOnAssetsChanged, getCachedAssets } from './modules/assets.js';
import { setupDocumentsUI, fetchDocuments, setOnDocumentsChanged, getCachedDocuments } from './modules/documents.js';
import { setupBillsUI, fetchBills, setOnBillsChanged, getCachedBills } from './modules/bills.js';
import { setupRemindersUI, fetchReminders, setOnRemindersChanged, getCachedReminders } from './modules/reminders.js';
import { setupMaintenanceUI, fetchMaintenance, setOnMaintenanceChanged } from './modules/maintenance.js';
import { setupDashboardUI, updateDashboard } from './modules/dashboard.js';
import { initEdaLab } from './modules/edaLab.js';
import { isDemoMode, enableDemoMode, disableDemoMode } from './modules/demoData.js';
import { renderExpenseCategoryChart, renderMonthlyTrendChart, renderAssetCategoryChart } from './charts/dashboardCharts.js';
import { isConfigured } from './config/supabase.js';
import { closeModal, showToast } from './utils/dom.js';
import { formatDate, formatCurrency } from './utils/formatters.js';
import { initInteractiveHeadings, setInteractiveHeadingText } from './utils/textRepel.js';

async function bootstrap() {
  console.log('Initializing LifeDesk...');

  // Setup UI event listeners
  initInteractiveHeadings();
  setupAuthUI();
  setupRouter();
  setupDashboardUI();
  setupExpensesUI();
  setupAssetsUI();
  setupDocumentsUI();
  setupBillsUI();
  setupRemindersUI();
  setupMaintenanceUI();
  setupDemoModeUI();
  setupGlobalModals();

  // Show config warning if .env.local keys are missing
  if (!isConfigured) {
    const banner = document.getElementById('config-warning-banner');
    if (banner) banner.classList.remove('hidden');
  }

  // Hook data changes to auto-refresh the Dashboard
  const refreshAllDashboard = () => {
    updateDashboard();
    updateReportsView();
  };

  setOnExpensesChanged(refreshAllDashboard);
  setOnAssetsChanged(refreshAllDashboard);
  setOnDocumentsChanged(refreshAllDashboard);
  setOnBillsChanged(refreshAllDashboard);
  setOnRemindersChanged(refreshAllDashboard);
  setOnMaintenanceChanged(refreshAllDashboard);

  // Hook view changes to re-render charts when visible
  onViewChange(viewName => {
    if (viewName === 'dashboard') {
      updateDashboard();
    } else if (viewName === 'reports') {
      updateReportsView();
    } else if (viewName === 'eda') {
      initEdaLab();
    } else if (viewName === 'profile') {
      updateProfileView();
    }
  });

  // Auth state listener
  onAuthChange((user, profile) => {
    const authWrapper = document.getElementById('auth-wrapper');
    const appShell = document.getElementById('app-shell');

    // If logging into a real account, exit demo mode
    if (isDemoMode()) {
      disableDemoMode();
      const banner = document.getElementById('demo-mode-banner');
      if (banner) banner.classList.add('hidden');
    }

    if (user) {
      if (authWrapper) authWrapper.classList.add('hidden');
      if (appShell) appShell.classList.remove('hidden');

      // Update sidebar profile meta
      const nameEl = document.getElementById('sidebar-user-name');
      const emailEl = document.getElementById('sidebar-user-email');
      const avatarEl = document.getElementById('sidebar-user-avatar');

      const displayName = profile?.fullName || user.email.split('@')[0];
      if (nameEl) nameEl.textContent = displayName;
      if (emailEl) emailEl.textContent = user.email;
      if (avatarEl) avatarEl.textContent = displayName.charAt(0).toUpperCase();

      // Fetch all user records
      loadAllUserData();
      navigateTo('dashboard');
    } else {
      if (!isDemoMode()) {
        if (authWrapper) authWrapper.classList.remove('hidden');
        if (appShell) appShell.classList.add('hidden');
      }
    }
  });

  // Check initial session
  await initAuth();
}

/**
 * Setup Demo Mode toggles and event handlers
 */
function setupDemoModeUI() {
  const btnExplore = document.getElementById('btn-explore-demo');
  const btnToggleTopbar = document.getElementById('btn-toggle-demo-topbar');
  const btnExit = document.getElementById('btn-exit-demo');

  if (btnExplore) {
    btnExplore.addEventListener('click', enterDemoMode);
  }

  if (btnToggleTopbar) {
    btnToggleTopbar.addEventListener('click', () => {
      if (isDemoMode()) {
        exitDemoMode();
      } else {
        enterDemoMode();
      }
    });
  }

  if (btnExit) {
    btnExit.addEventListener('click', exitDemoMode);
  }
}

function enterDemoMode() {
  enableDemoMode();

  // Show demo banner
  const banner = document.getElementById('demo-mode-banner');
  if (banner) banner.classList.remove('hidden');

  // Update topbar button text
  const btnToggleTopbar = document.getElementById('btn-toggle-demo-topbar');
  if (btnToggleTopbar) btnToggleTopbar.textContent = '↩ Exit Demo';

  // Ensure app shell is visible and auth screen is hidden
  const authWrapper = document.getElementById('auth-wrapper');
  const appShell = document.getElementById('app-shell');
  if (authWrapper) authWrapper.classList.add('hidden');
  if (appShell) appShell.classList.remove('hidden');

  // Update sidebar profile to show Demo Mode identity
  const nameEl = document.getElementById('sidebar-user-name');
  const emailEl = document.getElementById('sidebar-user-email');
  const avatarEl = document.getElementById('sidebar-user-avatar');
  if (nameEl) nameEl.textContent = 'Demo Explorer';
  if (emailEl) emailEl.textContent = 'demo@lifedesk.local';
  if (avatarEl) avatarEl.textContent = '🌟';

  showToast('Switched to Demo Mode (Example Data)', 'info');

  // Load demo data into caches and update UI
  loadAllUserData();
  navigateTo('dashboard');
}

function exitDemoMode() {
  disableDemoMode();

  // Hide demo banner
  const banner = document.getElementById('demo-mode-banner');
  if (banner) banner.classList.add('hidden');

  // Update topbar button text
  const btnToggleTopbar = document.getElementById('btn-toggle-demo-topbar');
  if (btnToggleTopbar) btnToggleTopbar.textContent = '🌟 Demo Mode';

  const user = getCurrentUser();
  const profile = getCurrentProfile();

  if (user) {
    // Restore real user identity
    const nameEl = document.getElementById('sidebar-user-name');
    const emailEl = document.getElementById('sidebar-user-email');
    const avatarEl = document.getElementById('sidebar-user-avatar');
    const displayName = profile?.fullName || user.email.split('@')[0];
    if (nameEl) nameEl.textContent = displayName;
    if (emailEl) emailEl.textContent = user.email;
    if (avatarEl) avatarEl.textContent = displayName.charAt(0).toUpperCase();

    showToast('Exited Demo Mode. Loaded your personal records.', 'success');
    loadAllUserData();
    navigateTo('dashboard');
  } else {
    // User wasn't signed in, go back to auth screen
    const authWrapper = document.getElementById('auth-wrapper');
    const appShell = document.getElementById('app-shell');
    if (authWrapper) authWrapper.classList.remove('hidden');
    if (appShell) appShell.classList.add('hidden');
    showToast('Exited Demo Mode', 'info');
  }
}

async function loadAllUserData() {
  try {
    await Promise.all([
      fetchExpenses(),
      fetchAssets(),
      fetchDocuments(),
      fetchBills(),
      fetchReminders(),
      fetchMaintenance()
    ]);
    updateDashboard();
  } catch (err) {
    console.error('Error loading initial data:', err);
  }
}

function updateReportsView() {
  const expenses = getCachedExpenses();
  const assets = getCachedAssets();

  renderExpenseCategoryChart('chart-reports-expense-cat', expenses);
  renderMonthlyTrendChart('chart-reports-monthly-trend', expenses);
  renderAssetCategoryChart('chart-reports-asset-cat', assets);

  // Calculate summary stats for reports
  let totalSpent = 0;
  let totalIncome = 0;
  expenses.forEach(e => {
    const amt = Number(e.amount) || 0;
    if (e.type === 'Income') totalIncome += amt;
    else totalSpent += amt;
  });

  const repSpent = document.getElementById('reports-total-spent');
  const repIncome = document.getElementById('reports-total-income');
  const repBalance = document.getElementById('reports-net-balance');

  if (repSpent) repSpent.textContent = formatCurrency(totalSpent);
  if (repIncome) repIncome.textContent = formatCurrency(totalIncome);
  if (repBalance) {
    const balance = totalIncome - totalSpent;
    repBalance.textContent = formatCurrency(balance);
    repBalance.className = balance >= 0 ? 'text-success font-bold' : 'text-danger font-bold';
  }
}

function updateProfileView() {
  const user = getCurrentUser();
  const profile = getCurrentProfile();
  const demoActive = isDemoMode();
  if (!user && !demoActive) return;

  const displayName = demoActive ? 'Demo Explorer' : (profile?.fullName || user.email.split('@')[0] || 'User');
  const displayEmail = demoActive ? 'demo@lifedesk.local' : (user.email || '');
  const displayUid = demoActive ? 'demo-explorer-sandbox-uid' : (user.id || '');
  const displayCreated = demoActive ? 'Demo Session (In-Memory)' : formatDate(user.created_at);

  const heroAvatar = document.getElementById('profile-hero-avatar');
  const heroName = document.getElementById('profile-hero-name');
  const heroEmail = document.getElementById('profile-hero-email');
  const accountBadge = document.getElementById('profile-account-badge');
  const emailBadge = document.getElementById('profile-email-badge');

  if (heroAvatar) {
    const initials = displayName.split(' ').filter(Boolean).map(n => n[0]).join('').slice(0, 2).toUpperCase();
    heroAvatar.textContent = demoActive ? '🌟' : (initials || 'U');
  }
  if (heroName) setInteractiveHeadingText(heroName, displayName);
  if (heroEmail) heroEmail.textContent = displayEmail;
  if (accountBadge) {
    accountBadge.textContent = demoActive ? 'Demo Mode' : 'Active Account';
    accountBadge.className = `badge ${demoActive ? 'badge-warning' : 'badge-success'}`;
  }
  if (emailBadge) {
    emailBadge.textContent = demoActive ? 'Demo' : 'Verified';
    emailBadge.className = `badge ${demoActive ? 'badge-warning' : 'badge-info'}`;
  }

  const nameInput = document.getElementById('profile-display-name');
  const emailInput = document.getElementById('profile-display-email');
  const idInput = document.getElementById('profile-user-id');
  const createdInput = document.getElementById('profile-created-at');

  if (nameInput) nameInput.value = displayName;
  if (emailInput) emailInput.value = displayEmail;
  if (idInput) idInput.value = displayUid;
  if (createdInput) createdInput.value = displayCreated;

  const copyBtn = document.getElementById('btn-copy-uid');
  if (copyBtn && !copyBtn.dataset.bound) {
    copyBtn.dataset.bound = 'true';
    copyBtn.addEventListener('click', async () => {
      const uidVal = document.getElementById('profile-user-id')?.value || '';
      if (!uidVal) return;
      try {
        await navigator.clipboard.writeText(uidVal);
        copyBtn.textContent = 'Copied! ✓';
        showToast('Supabase Auth UID copied to clipboard', 'success');
        setTimeout(() => {
          copyBtn.textContent = 'Copy';
        }, 2000);
      } catch (err) {
        showToast('Could not copy UID', 'error');
      }
    });
  }
}

function setupGlobalModals() {
  // Close modals on 'x' button or clicking cancel button
  document.querySelectorAll('[data-dismiss="modal"]').forEach(btn => {
    btn.addEventListener('click', () => {
      const modal = btn.closest('.modal');
      if (modal) closeModal(modal.id);
    });
  });

  // Close when clicking modal backdrop
  document.querySelectorAll('.modal-backdrop').forEach(bd => {
    bd.addEventListener('click', () => {
      const modal = bd.closest('.modal');
      if (modal) closeModal(modal.id);
    });
  });
}

// Start application when DOM is ready
if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', bootstrap);
} else {
  bootstrap();
}
