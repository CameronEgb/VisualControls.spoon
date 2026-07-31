# VisualControls.spoon 💡

> 🤖 **AI-Generated Tool Notice**: This tool, Spoon package, and showcase web page were created with the assistance of AI (Google Antigravity).

> **Native macOS Control Center aesthetics for Night Shift, Display Filter, and Brightness controls right from your menu bar.**

`VisualControls.spoon` is a lightweight, high-performance Hammerspoon plugin that adds a sleek, 2-tier dark glass popover card to your macOS menu bar. Designed with authentic macOS Control Center visual fidelity (`#141414` backdrop + `#282828` elevated card with 1.25px translucent borders), it provides unified display controls and an integrated fast window switcher.

---

## ✨ Features

- **💡 Vector Menu Bar Silhouette**: High-DPI lightbulb icon drawn dynamically using `hs.canvas` and registered as a template image for native macOS dark/light menu bar tinting.
- **🎨 2-Tier Dark Glass Aesthetics**: Double-background panel architecture featuring blurred backdrops, crisp 1.25px borders, and soft outer drop shadows matching macOS Control Center UI design.
- **🎛️ 3 Smooth Precision Sliders**:
  - **🌙 Night Shift**: Fine-tune warmth (Neutral `0%` on right to Warmest `50%` cap on left).
  - **👁️ Filter Intensity**: Adjust custom display filter opacity (`0%` on right to `100%` on left).
  - **☀️ Display Brightness**: Smooth system display brightness adjustment (`100%` on right to `0%` on left).
- **🔍 In-Track Vector Icons**: Adaptive monochrome in-track icons (crescent moon, eye, sun) with dynamic contrast tinting based on slider fill position.
- **⚡ Fast Window Switcher**: Integrated `Option+Tab` (`Alt+Tab`) and `Option+Shift+Tab` window switcher with live window thumbnails.

---

## 📋 Prerequisites

Before installing `VisualControls.spoon`, ensure you have installed the following required dependencies:

1. **[Hammerspoon](https://www.hammerspoon.org/)**
   ```bash
   brew install --cask hammerspoon
   ```
2. **[nightlight CLI](https://github.com/smudge/nightlight)** (for Night Shift temperature control)
   ```bash
   brew install nightlight
   ```
3. **`filter-control` binary** (placed at `~/.local/bin/filter-control` for custom display filtering)
   ```bash
   mkdir -p ~/.local/bin
   # Ensure filter-control is executable and on your PATH
   chmod +x ~/.local/bin/filter-control
   ```

---

## 🚀 Quick Start Installation

### 1. Clone the Spoon
Clone `VisualControls.spoon` directly into your Hammerspoon Spoons directory:

```bash
git clone https://github.com/cameronegbert/VisualControls.spoon ~/.hammerspoon/Spoons/VisualControls.spoon
```

### 2. Load in Hammerspoon
Add the following line to your `~/.hammerspoon/init.lua` configuration file:

```lua
hs.spoons.loadSpoon("VisualControls"):init()
```

### 3. Reload Hammerspoon
Click the Hammerspoon menu bar icon and select **Reload Config**, or run `hs.reload()` in the Hammerspoon console.

---

## ⚙️ Configuration & Customization

If your binary paths differ from default locations, you can customize them in your `~/.hammerspoon/init.lua` before calling `:init()`:

```lua
local vc = hs.spoons.loadSpoon("VisualControls")

-- Optional custom path overrides:
vc.nightlightPath = "/usr/local/bin/nightlight"
vc.filterBin = os.getenv("HOME") .. "/bin/filter-control"

vc:init()
```

---

## 🎹 Keyboard Shortcuts

- **`Option + Tab`**: Switch forward through active application windows with live thumbnail previews.
- **`Option + Shift + Tab`**: Switch backward through active application windows.

---

## 📄 License

This project is licensed under the [MIT License](LICENSE).
