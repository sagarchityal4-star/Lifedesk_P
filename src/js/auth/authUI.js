/**
 * LifeDesk - Auth UI Controller
 * Manages Auth forms, tab switching, input validation, and user feedback
 */
import { signUp, signIn, signOut } from './authService.js';
import { showToast, setButtonLoading, showFormError, clearFormError } from '../utils/dom.js';
import { setInteractiveHeadingText } from '../utils/textRepel.js';

export function setupAuthUI() {
  const loginForm = document.getElementById('login-form');
  const registerForm = document.getElementById('register-form');
  const tabLogin = document.getElementById('tab-login');
  const tabRegister = document.getElementById('tab-register');
  const loginBox = document.getElementById('login-box');
  const registerBox = document.getElementById('register-box');
  const authTabsContainer = document.getElementById('auth-tabs-container');
  const authHeading = document.getElementById('auth-card-heading');
  const authSubtitle = document.getElementById('auth-card-subtitle');

  // Dismissible Supabase Config Warning Banner
  const dismissConfigBtn = document.getElementById('btn-dismiss-config-banner');
  const configBanner = document.getElementById('config-warning-banner');
  if (dismissConfigBtn && configBanner) {
    dismissConfigBtn.addEventListener('click', () => {
      configBanner.classList.add('hidden');
    });
  }

  // Show/Hide Password Eye Toggles
  document.querySelectorAll('.password-toggle-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      const targetId = btn.dataset.target;
      const input = targetId ? document.getElementById(targetId) : null;
      if (!input) return;

      const isHidden = input.type === 'password';
      input.type = isHidden ? 'text' : 'password';
      btn.setAttribute('aria-label', isHidden ? 'Hide password' : 'Show password');

      const eyeIcon = btn.querySelector('.icon-eye');
      const eyeOffIcon = btn.querySelector('.icon-eye-off');
      if (eyeIcon && eyeOffIcon) {
        eyeIcon.classList.toggle('hidden', isHidden);
        eyeOffIcon.classList.toggle('hidden', !isHidden);
      }
    });
  });

  // Tab switching
  if (tabLogin && tabRegister) {
    tabLogin.addEventListener('click', () => {
      tabLogin.classList.add('active');
      tabRegister.classList.remove('active');
      tabLogin.setAttribute('aria-selected', 'true');
      tabRegister.setAttribute('aria-selected', 'false');
      if (authTabsContainer) authTabsContainer.classList.remove('register-active');
      if (authHeading) setInteractiveHeadingText(authHeading, 'Welcome back');
      if (authSubtitle) authSubtitle.textContent = 'Sign in to access your personal workspace.';
      loginBox.classList.remove('hidden');
      registerBox.classList.add('hidden');
      clearFormError(loginForm);
      clearFormError(registerForm);
    });

    tabRegister.addEventListener('click', () => {
      tabRegister.classList.add('active');
      tabLogin.classList.remove('active');
      tabRegister.setAttribute('aria-selected', 'true');
      tabLogin.setAttribute('aria-selected', 'false');
      if (authTabsContainer) authTabsContainer.classList.add('register-active');
      if (authHeading) setInteractiveHeadingText(authHeading, 'Create your workspace');
      if (authSubtitle) authSubtitle.textContent = 'Start organizing your finances, assets, and tasks.';
      registerBox.classList.remove('hidden');
      loginBox.classList.add('hidden');
      clearFormError(loginForm);
      clearFormError(registerForm);
    });
  }

  // Handle Login submission
  if (loginForm) {
    loginForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      clearFormError(loginForm);

      const email = document.getElementById('login-email').value.trim();
      const password = document.getElementById('login-password').value;
      const submitBtn = loginForm.querySelector('button[type="submit"]');

      if (!email || !password) {
        showFormError(loginForm, 'Please fill in both email and password.');
        return;
      }

      setButtonLoading(submitBtn, true, 'Signing in...');

      try {
        await signIn(email, password);
        showToast('Successfully signed in!', 'success');
      } catch (err) {
        console.error('Login error:', err);
        let msg = err.message || 'Login failed. Please verify your credentials.';
        if (msg.includes('Invalid login credentials')) {
          msg = 'Incorrect email or password. Please try again.';
        } else if (msg.includes('Email not confirmed')) {
          msg = 'Please check your inbox and confirm your email before signing in.';
        }
        showFormError(loginForm, msg);
      } finally {
        setButtonLoading(submitBtn, false);
      }
    });
  }

  // Handle Register submission
  if (registerForm) {
    registerForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      clearFormError(registerForm);

      const fullName = document.getElementById('register-name').value.trim();
      const email = document.getElementById('register-email').value.trim();
      const password = document.getElementById('register-password').value;
      const confirmPassword = document.getElementById('register-confirm-password').value;
      const submitBtn = registerForm.querySelector('button[type="submit"]');

      // Validation
      if (!fullName) {
        showFormError(registerForm, 'Please enter your full name.');
        return;
      }
      if (!email || !email.includes('@')) {
        showFormError(registerForm, 'Please enter a valid email address.');
        return;
      }
      if (password.length < 6) {
        showFormError(registerForm, 'Password must be at least 6 characters long.');
        return;
      }
      if (password !== confirmPassword) {
        showFormError(registerForm, 'Passwords do not match. Please re-enter.');
        return;
      }

      setButtonLoading(submitBtn, true, 'Creating account...');

      try {
        const data = await signUp(fullName, email, password);
        if (data.session) {
          showToast(`Welcome to LifeDesk, ${fullName}!`, 'success');
        } else {
          showToast('Account created! Please check your email to confirm registration.', 'info', 6000);
          // Switch to login tab
          if (tabLogin) tabLogin.click();
        }
      } catch (err) {
        console.error('Registration error:', err);
        let msg = err.message || 'Registration failed. Please try again.';
        if (msg.includes('User already registered')) {
          msg = 'An account with this email already exists. Try signing in.';
        }
        showFormError(registerForm, msg);
      } finally {
        setButtonLoading(submitBtn, false);
      }
    });
  }

  // Handle Logout button clicks
  const logoutButtons = document.querySelectorAll('.btn-logout');
  logoutButtons.forEach(btn => {
    btn.addEventListener('click', async (e) => {
      e.preventDefault();
      try {
        await signOut();
        showToast('You have been logged out.', 'info');
      } catch (err) {
        console.error('Logout error:', err);
      }
    });
  });
}
