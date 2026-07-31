document.addEventListener('DOMContentLoaded', () => {
  // Elements
  const menubarIconBtn = document.getElementById('menubarIconBtn');
  const popoverPanel = document.getElementById('popoverPanel');
  const mockClock = document.getElementById('mockClock');
  const logOutput = document.getElementById('logOutput');
  const toast = document.getElementById('toast');

  // Display Overlay Layers
  const wallpaperBg = document.getElementById('wallpaperBg');
  const nightshiftOverlay = document.getElementById('nightshiftOverlay');
  const filterOverlay = document.getElementById('filterOverlay');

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

  // 3. Slider logic synced with Hammerspoon canvas rules & live wallpaper color overlays
  // Range thumb position p: 0.0 (far left) to 1.0 (far right)
  
  // Night Shift: Right (p=1.0) = neutral 0%, Left (p=0.0) = warmest 50°
  function updateNightShift() {
    const val = parseInt(nsInput.value, 10);
    const p = val / 100;
    
    // Fill track width moves with range thumb
    nsFill.style.width = `${p * 100}%`;
    
    // Night Shift temp value (0 at right, 50 at left)
    const nsValue = Math.round((1.0 - p) * 50);
    if (nsValue === 0) {
      nsValueText.textContent = 'Neutral (0°)';
    } else if (nsValue === 50) {
      nsValueText.textContent = 'Most Warm (50°)';
    } else {
      nsValueText.textContent = `${nsValue}° Warm`;
    }
    
    // Live visual color shift on wallpaper preview
    if (nightshiftOverlay) {
      nightshiftOverlay.style.opacity = (1.0 - p) * 0.65;
    }

    // Adaptive icon tinting
    if (p > 0.12) {
      nsIcon.classList.add('dark-tint');
      nsIcon.classList.remove('light-tint');
    } else {
      nsIcon.classList.add('light-tint');
      nsIcon.classList.remove('dark-tint');
    }
  }

  // Filter Intensity: Right (p=1.0) = 0% filter, Left (p=0.0) = 100% filter
  function updateFilterIntensity() {
    const val = parseInt(fiInput.value, 10);
    const p = val / 100;
    
    fiFill.style.width = `${p * 100}%`;
    
    const filterPercent = Math.round((1.0 - p) * 100);
    fiValueText.textContent = `${filterPercent}%`;

    // Live visual dark filter overlay on wallpaper preview
    if (filterOverlay) {
      filterOverlay.style.opacity = (1.0 - p) * 0.85;
    }

    if (p > 0.12) {
      fiIcon.classList.add('dark-tint');
      fiIcon.classList.remove('light-tint');
    } else {
      fiIcon.classList.add('light-tint');
      fiIcon.classList.remove('dark-tint');
    }
  }

  // Brightness: Right (p=1.0) = 100% brightness, Left (p=0.0) = 0% brightness
  function updateBrightness() {
    const val = parseInt(brInput.value, 10);
    const p = val / 100;
    
    brFill.style.width = `${p * 100}%`;
    const brightPercent = Math.round(p * 100);
    brValueText.textContent = `${brightPercent}%`;

    // Live display brightness dimming on wallpaper preview
    if (wallpaperBg) {
      const brightFactor = Math.max(0.15, p);
      wallpaperBg.style.filter = `brightness(${brightFactor})`;
    }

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
      const p = nsInput.value / 100;
      const nsVal = Math.round((1.0 - p) * 50);
      logEvent(`hs.task nightlight temp ${nsVal}`);
    });
  }

  if (fiInput) {
    fiInput.addEventListener('input', () => {
      updateFilterIntensity();
      const p = fiInput.value / 100;
      const intensity = (1.0 - p).toFixed(2);
      logEvent(`hs.task filter-control ${intensity}`);
    });
  }

  if (brInput) {
    brInput.addEventListener('input', () => {
      updateBrightness();
      logEvent(`hs.brightness.set(${brInput.value})`);
    });
  }

  // Initialize Slider Views & Overlays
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
