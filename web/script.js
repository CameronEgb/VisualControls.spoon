document.addEventListener('DOMContentLoaded', () => {
  // Elements
  const menubarIconBtn = document.getElementById('menubarIconBtn');
  const popoverPanel = document.getElementById('popoverPanel');
  const mockClock = document.getElementById('mockClock');
  const logOutput = document.getElementById('logOutput');
  const toast = document.getElementById('toast');

  // Sliders & Inputs
  const nsInput = document.getElementById('nsInput');
  const nsFill = document.getElementById('nsFill');
  const nsValueText = document.getElementById('nsValueText');
  const nsIcon = document.getElementById('nsIcon');

  const fiInput = document.getElementById('fiInput');
  const fiFill = document.getElementById('fiFill');
  const fiValueText = document.getElementById('fiValueText');
  const fiIcon = document.getElementById('fiIcon');

  const brInput = document.getElementById('brInput');
  const brFill = document.getElementById('brFill');
  const brValueText = document.getElementById('brValueText');
  const brIcon = document.getElementById('brIcon');

  // Copy Buttons
  const copyCloneBtn = document.getElementById('copyCloneBtn');
  const copyLuaBtn = document.getElementById('copyLuaBtn');
  const cloneCmd = document.getElementById('cloneCmd');
  const luaCmd = document.getElementById('luaCmd');

  // 1. Live Clock update
  function updateClock() {
    const now = new Date();
    const hours = String(now.getHours()).padStart(2, '0');
    const minutes = String(now.getMinutes()).padStart(2, '0');
    if (mockClock) {
      mockClock.textContent = `${hours}:${minutes}`;
    }
  }
  updateClock();
  setInterval(updateClock, 30000);

  // 2. Toggle Popover Panel
  if (menubarIconBtn && popoverPanel) {
    menubarIconBtn.addEventListener('click', (e) => {
      e.stopPropagation();
      const isOpen = popoverPanel.classList.toggle('open');
      menubarIconBtn.classList.toggle('active', isOpen);
      logEvent(`VisualControls:${isOpen ? 'show' : 'hide'}() popover canvas toggled.`);
    });
  }

  // 3. Slider logic matching Hammerspoon canvas rules
  // Night Shift: Right (val=0) -> neutral 0%, Left (val=50) -> warmest cap 50%
  function updateNightShift() {
    const val = parseInt(nsInput.value, 10);
    // Percentage warmth: 0 to 50 mapped to 0% - 100% warmth
    const warmthPercent = Math.round((val / 50) * 100);
    // Fill ratio: in Lua: p = 1.0 - (nsValue / 50)
    const p = 1.0 - (val / 50);
    nsFill.style.width = `${p * 100}%`;
    nsValueText.textContent = val === 0 ? '0% (Neutral)' : `${val}° Warm (${warmthPercent}%)`;
    
    // Tint icon
    if (p > 0.12) {
      nsIcon.classList.add('dark-tint');
      nsIcon.classList.remove('light-tint');
    } else {
      nsIcon.classList.add('light-tint');
      nsIcon.classList.remove('dark-tint');
    }
  }

  // Filter Intensity: Right (val=0) -> 0% filter, Left (val=100) -> 100% filter
  function updateFilterIntensity() {
    const val = parseInt(fiInput.value, 10);
    // In Lua: _G.previousIntensity = 1.0 - p. Left (val=100) -> 1.0 filter. Right (val=0) -> 0.0 filter.
    const p = 1.0 - (val / 100);
    fiFill.style.width = `${p * 100}%`;
    fiValueText.textContent = `${val}%`;

    if (p > 0.12) {
      fiIcon.classList.add('dark-tint');
      fiIcon.classList.remove('light-tint');
    } else {
      fiIcon.classList.add('light-tint');
      fiIcon.classList.remove('dark-tint');
    }
  }

  // Brightness: Right (val=100) -> 100%, Left (val=0) -> 0%
  function updateBrightness() {
    const val = parseInt(brInput.value, 10);
    const p = val / 100;
    brFill.style.width = `${p * 100}%`;
    brValueText.textContent = `${val}%`;

    if (p > 0.12) {
      brIcon.classList.add('dark-tint');
      brIcon.classList.remove('light-tint');
    } else {
      brIcon.classList.add('light-tint');
      brIcon.classList.remove('dark-tint');
    }
  }

  // Attach Input Listeners
  if (nsInput) {
    nsInput.addEventListener('input', () => {
      updateNightShift();
      logEvent(`hs.task nightlight temp ${nsInput.value}`);
    });
  }

  if (fiInput) {
    fiInput.addEventListener('input', () => {
      updateFilterIntensity();
      const intensity = (fiInput.value / 100).toFixed(2);
      logEvent(`hs.task filter-control ${intensity}`);
    });
  }

  if (brInput) {
    brInput.addEventListener('input', () => {
      updateBrightness();
      logEvent(`hs.brightness.set(${brInput.value})`);
    });
  }

  // Initialize Slider Views
  updateNightShift();
  updateFilterIntensity();
  updateBrightness();

  // Log Output helper
  function logEvent(msg) {
    if (logOutput) {
      logOutput.textContent = `> ${msg}`;
    }
  }

  // 4. Toast & Copy to Clipboard
  function showToast(text) {
    if (!toast) return;
    toast.textContent = text;
    toast.classList.add('show');
    setTimeout(() => {
      toast.classList.remove('show');
    }, 2500);
  }

  function copyText(textElement, btn) {
    const text = textElement.textContent.trim();
    navigator.clipboard.writeText(text).then(() => {
      showToast('Copied to clipboard!');
      const span = btn.querySelector('span');
      const originalText = span ? span.textContent : '';
      if (span) span.textContent = 'Copied!';
      setTimeout(() => {
        if (span) span.textContent = originalText;
      }, 2000);
    }).catch(err => {
      console.error('Copy failed:', err);
    });
  }

  if (copyCloneBtn && cloneCmd) {
    copyCloneBtn.addEventListener('click', () => copyText(cloneCmd, copyCloneBtn));
  }

  if (copyLuaBtn && luaCmd) {
    copyLuaBtn.addEventListener('click', () => copyText(luaCmd, copyLuaBtn));
  }
});
