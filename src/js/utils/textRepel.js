/**
 * LifeDesk - Physics-Based Interactive Text Repel / Attract Utility
 * Inspired by Componentry (@componentry/text-repel) with spring dynamics
 * (mode, radius, strength, stiffness, damping, mass) implemented in Vanilla ES Modules.
 *
 * Accessibility & Performance Guarantees:
 * - Respects `prefers-reduced-motion: reduce`
 * - Disables cursor tracking automatically on coarse/touch-only pointers
 * - Sets `aria-label` on host heading and `aria-hidden="true"` on split glyph spans
 * - Splits by word boundaries first so multi-word headings never wrap mid-word
 * - Pauses requestAnimationFrame completely once all springs settle at rest
 */

export const DEFAULT_TEXT_REPEL_OPTIONS = {
  mode: 'repel',     // 'repel' | 'attract'
  radius: 110,       // Cursor influence radius in px
  strength: 24,      // Maximum pixel displacement
  stiffness: 180,    // Spring stiffness
  damping: 14,       // Spring damping
  mass: 0.4,         // Spring mass
  letterClass: ''    // Optional extra CSS class per glyph
};

const instances = new WeakMap();

function shouldAnimate() {
  if (typeof window === 'undefined' || !window.matchMedia) return false;
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const coarsePointer = window.matchMedia('(hover: none), (pointer: coarse)').matches;
  return !reducedMotion && !coarsePointer;
}

/**
 * Splits element text into word wrappers and transformable glyph spans
 * while preserving original plain text for screen readers via aria-label.
 */
function buildCharacterSpans(el, text, letterClass = '') {
  const cleanText = String(text ?? '').replace(/\s+/g, ' ').trim();
  el.setAttribute('aria-label', cleanText);
  el.textContent = '';

  const chars = [];
  const tokens = cleanText.split(/(\s+)/);

  tokens.forEach(token => {
    if (!token) return;

    if (/^\s+$/.test(token)) {
      const spaceNode = document.createTextNode(' ');
      el.appendChild(spaceNode);
      return;
    }

    const wordSpan = document.createElement('span');
    wordSpan.className = 'text-repel-word';
    wordSpan.setAttribute('aria-hidden', 'true');

    for (const ch of Array.from(token)) {
      const charSpan = document.createElement('span');
      charSpan.className = letterClass ? `text-repel-char ${letterClass}` : 'text-repel-char';
      charSpan.textContent = ch;
      wordSpan.appendChild(charSpan);

      chars.push({
        el: charSpan,
        cx: 0,
        cy: 0,
        x: 0,
        y: 0,
        vx: 0,
        vy: 0,
        tx: 0,
        ty: 0
      });
    }

    el.appendChild(wordSpan);
  });

  return chars;
}

/**
 * Attaches spring-physics Text Repel/Attract behavior to a DOM heading element.
 */
export function attachTextRepel(el, userOptions = {}) {
  if (!el) return null;

  const existing = instances.get(el);
  if (existing) {
    existing.destroy();
  }

  const options = {
    ...DEFAULT_TEXT_REPEL_OPTIONS,
    ...userOptions
  };

  const originalText = (el.dataset.repelText || el.textContent || '').replace(/\s+/g, ' ').trim();
  el.dataset.repelText = originalText;

  if (!shouldAnimate()) {
    el.classList.remove('text-repel-active');
    el.removeAttribute('aria-label');
    el.textContent = originalText;
    const staticController = {
      options,
      setText(nextText) {
        const cleaned = String(nextText ?? '').replace(/\s+/g, ' ').trim();
        el.dataset.repelText = cleaned;
        el.textContent = cleaned;
      },
      destroy() {
        instances.delete(el);
      }
    };
    instances.set(el, staticController);
    return staticController;
  }

  el.classList.add('text-repel-active');
  let chars = buildCharacterSpans(el, originalText, options.letterClass);
  let pointerX = 0;
  let pointerY = 0;
  let pointerActive = false;
  let rafId = null;
  let lastTime = 0;
  let centersDirty = true;

  function measureCenters() {
    for (let i = 0; i < chars.length; i++) {
      const c = chars[i];
      const rect = c.el.getBoundingClientRect();
      // Subtract current translation so rest center stays accurate
      c.cx = rect.left + rect.width * 0.5 - c.x;
      c.cy = rect.top + rect.height * 0.5 - c.y;
    }
    centersDirty = false;
  }

  function updateTargets() {
    if (centersDirty) {
      measureCenters();
    }

    const r = Math.max(1, Number(options.radius) || 110);
    const maxStrength = Number(options.strength) || 24;
    const dir = options.mode === 'attract' ? 1 : -1;

    for (let i = 0; i < chars.length; i++) {
      const c = chars[i];
      if (!pointerActive) {
        c.tx = 0;
        c.ty = 0;
        continue;
      }

      const dx = pointerX - c.cx;
      const dy = pointerY - c.cy;
      const dist = Math.hypot(dx, dy);

      if (dist < r && dist > 0.001) {
        const falloff = 1 - dist / r;
        const mag = maxStrength * falloff * falloff;
        c.tx = (dx / dist) * mag * dir;
        c.ty = (dy / dist) * mag * dir;
      } else {
        c.tx = 0;
        c.ty = 0;
      }
    }
  }

  function step(timestamp) {
    if (!lastTime) lastTime = timestamp;
    const rawDt = (timestamp - lastTime) / 1000;
    lastTime = timestamp;
    const dt = Math.min(rawDt, 0.032); // Clamp dt to prevent tab-switch jumps

    const k = Number(options.stiffness) || 180;
    const c = Number(options.damping) || 14;
    const m = Math.max(0.05, Number(options.mass) || 0.4);

    let moving = false;

    for (let i = 0; i < chars.length; i++) {
      const ch = chars[i];
      const ax = (k * (ch.tx - ch.x) - c * ch.vx) / m;
      const ay = (k * (ch.ty - ch.y) - c * ch.vy) / m;

      ch.vx += ax * dt;
      ch.vy += ay * dt;
      ch.x += ch.vx * dt;
      ch.y += ch.vy * dt;

      if (
        Math.abs(ch.tx - ch.x) > 0.04 ||
        Math.abs(ch.ty - ch.y) > 0.04 ||
        Math.abs(ch.vx) > 0.04 ||
        Math.abs(ch.vy) > 0.04
      ) {
        moving = true;
        ch.el.style.transform = `translate3d(${ch.x.toFixed(2)}px, ${ch.y.toFixed(2)}px, 0)`;
      } else if (ch.x !== ch.tx || ch.y !== ch.ty) {
        ch.x = ch.tx;
        ch.y = ch.ty;
        ch.vx = 0;
        ch.vy = 0;
        ch.el.style.transform =
          ch.x === 0 && ch.y === 0 ? '' : `translate3d(${ch.x.toFixed(2)}px, ${ch.y.toFixed(2)}px, 0)`;
      }
    }

    if (moving) {
      rafId = window.requestAnimationFrame(step);
    } else {
      rafId = null;
      lastTime = 0;
    }
  }

  function ensureLoop() {
    if (rafId === null) {
      lastTime = 0;
      rafId = window.requestAnimationFrame(step);
    }
  }

  // Listen on window mousemove so cursor proximity works smoothly even slightly
  // outside tight heading line-boxes without clipping or jittering on edge entry.
  function onWindowMouseMove(e) {
    pointerX = e.clientX;
    pointerY = e.clientY;

    const hostRect = el.getBoundingClientRect();
    if (hostRect.width === 0 || hostRect.height === 0) return;

    const pad = (Number(options.radius) || 110) + 20;
    const nearHost =
      pointerX >= hostRect.left - pad &&
      pointerX <= hostRect.right + pad &&
      pointerY >= hostRect.top - pad &&
      pointerY <= hostRect.bottom + pad;

    if (nearHost) {
      if (!pointerActive) {
        centersDirty = true;
      }
      pointerActive = true;
      updateTargets();
      ensureLoop();
    } else if (pointerActive) {
      pointerActive = false;
      updateTargets();
      ensureLoop();
    }
  }

  function onMouseLeaveWindow() {
    if (pointerActive) {
      pointerActive = false;
      updateTargets();
      ensureLoop();
    }
  }

  function onLayoutChange() {
    centersDirty = true;
  }

  window.addEventListener('mousemove', onWindowMouseMove, { passive: true });
  document.addEventListener('mouseleave', onMouseLeaveWindow);
  window.addEventListener('resize', onLayoutChange, { passive: true });
  window.addEventListener('scroll', onLayoutChange, { passive: true });

  const controller = {
    options,
    setText(nextText) {
      const cleaned = String(nextText ?? '').replace(/\s+/g, ' ').trim();
      if (cleaned === el.dataset.repelText && el.querySelector('.text-repel-char')) return;
      el.dataset.repelText = cleaned;
      chars = buildCharacterSpans(el, cleaned, options.letterClass);
      centersDirty = true;
      pointerActive = false;
      if (rafId !== null) {
        window.cancelAnimationFrame(rafId);
        rafId = null;
      }
    },
    destroy() {
      if (rafId !== null) {
        window.cancelAnimationFrame(rafId);
        rafId = null;
      }
      window.removeEventListener('mousemove', onWindowMouseMove);
      document.removeEventListener('mouseleave', onMouseLeaveWindow);
      window.removeEventListener('resize', onLayoutChange);
      window.removeEventListener('scroll', onLayoutChange);
      el.classList.remove('text-repel-active');
      el.removeAttribute('aria-label');
      el.textContent = el.dataset.repelText || '';
      instances.delete(el);
    }
  };

  instances.set(el, controller);
  return controller;
}

/**
 * Updates text on an interactive heading while preserving its spring animation.
 */
export function setInteractiveHeadingText(el, nextText) {
  if (!el) return;
  const ctrl = instances.get(el);
  if (ctrl) {
    ctrl.setText(nextText);
  } else {
    el.textContent = nextText;
  }
}

/**
 * Reusable declarative initializer: scans `[data-text-repel]` headings
 * and attaches consistent, dataset/page-tuned interactive settings.
 */
export function initInteractiveHeadings(root = document) {
  const targets = root.querySelectorAll('[data-text-repel]');
  targets.forEach(el => {
    const opts = {
      mode: el.dataset.repelMode || DEFAULT_TEXT_REPEL_OPTIONS.mode,
      radius: el.dataset.repelRadius ? Number(el.dataset.repelRadius) : DEFAULT_TEXT_REPEL_OPTIONS.radius,
      strength: el.dataset.repelStrength ? Number(el.dataset.repelStrength) : DEFAULT_TEXT_REPEL_OPTIONS.strength,
      stiffness: el.dataset.repelStiffness ? Number(el.dataset.repelStiffness) : DEFAULT_TEXT_REPEL_OPTIONS.stiffness,
      damping: el.dataset.repelDamping ? Number(el.dataset.repelDamping) : DEFAULT_TEXT_REPEL_OPTIONS.damping,
      mass: el.dataset.repelMass ? Number(el.dataset.repelMass) : DEFAULT_TEXT_REPEL_OPTIONS.mass
    };
    attachTextRepel(el, opts);
  });
}
