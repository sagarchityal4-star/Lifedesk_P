/**
 * LifeDesk - View Router
 * Handles navigation between modules without full page reloads
 */
import { setInteractiveHeadingText } from './utils/textRepel.js';

let activeView = 'dashboard';
const viewListeners = [];

export function onViewChange(callback) {
  viewListeners.push(callback);
}

export function navigateTo(viewName) {
  const views = document.querySelectorAll('.view-section');
  const navLinks = document.querySelectorAll('.sidebar-nav .nav-link');
  const pageTitle = document.getElementById('current-page-title');
  const sidebar = document.getElementById('sidebar');
  const backdrop = document.getElementById('sidebar-backdrop');

  let targetView = document.getElementById(`view-${viewName}`);
  if (!targetView) {
    viewName = 'dashboard';
    targetView = document.getElementById('view-dashboard');
  }

  // Update active view DOM
  views.forEach(v => v.classList.remove('active'));
  if (targetView) {
    targetView.classList.add('active');
  }

  // Update nav links
  navLinks.forEach(link => {
    if (link.dataset.view === viewName) {
      link.classList.add('active');
    } else {
      link.classList.remove('active');
    }
  });

  // Update title
  if (pageTitle) {
    const titles = {
      dashboard: 'Dashboard Overview',
      expenses: 'Expenses & Income Management',
      assets: 'Assets & Personal Belongings',
      documents: 'Documents & Expiry Tracking',
      bills: 'Bills & Payment Tracking',
      reminders: 'Reminders & Tasks',
      maintenance: 'Maintenance Records',
      reports: 'Analytics & Visualization Reports',
      eda: 'EDA Lab & Exploratory Analytics',
      profile: 'User Profile & Settings',
      team: 'Team & Contributions'
    };
    setInteractiveHeadingText(pageTitle, titles[viewName] || 'LifeDesk');
  }

  // Close mobile sidebar if open
  if (sidebar && sidebar.classList.contains('open')) {
    sidebar.classList.remove('open');
    if (backdrop) backdrop.classList.remove('active');
  }

  activeView = viewName;

  // Trigger view change listeners
  viewListeners.forEach(cb => {
    try {
      cb(viewName);
    } catch (err) {
      console.error('Error in view listener:', err);
    }
  });
}

export function getCurrentView() {
  return activeView;
}

export function setupRouter() {
  // Bind click on sidebar nav links
  const navLinks = document.querySelectorAll('[data-view]');
  navLinks.forEach(link => {
    link.addEventListener('click', (e) => {
      e.preventDefault();
      const view = link.dataset.view;
      if (view) {
        navigateTo(view);
      }
    });
  });

  // Mobile menu button toggle
  const mobileBtn = document.getElementById('mobile-menu-toggle');
  const sidebar = document.getElementById('sidebar');
  const backdrop = document.getElementById('sidebar-backdrop');

  if (mobileBtn && sidebar) {
    mobileBtn.addEventListener('click', () => {
      sidebar.classList.toggle('open');
      if (backdrop) backdrop.classList.toggle('active');
    });
  }

  if (backdrop && sidebar) {
    backdrop.addEventListener('click', () => {
      sidebar.classList.remove('open');
      backdrop.classList.remove('active');
    });
  }
}
