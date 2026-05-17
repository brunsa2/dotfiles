#!/usr/bin/env bash
# macOS preferences — run once per new machine: `bash macos/macos.sh`
# Idempotent: re-running just re-writes the same values.
# Affected services (Dock, Finder, SystemUIServer) restart at the end.
# Trackpad changes apply on next login.
#
# Active lines mirror what's already set on the source machine, so running
# this is a no-op on a configured machine. Commented lines document common
# tweaks — uncomment and edit to apply.

set -euo pipefail

# ─── Keyboard ──────────────────────────────────────────────────────────
defaults write NSGlobalDomain KeyRepeat -int 6
defaults write NSGlobalDomain InitialKeyRepeat -int 35

# Disable press-and-hold accent menu — held key repeats instead.
# Huge in vim; harmless elsewhere unless you type in accented languages.
# defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# ─── Finder ────────────────────────────────────────────────────────────
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder FXPreferredViewStyle -string "clmv"  # column view

# Show file extensions everywhere (security + clarity)
# defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Show ~/Library (Apple hides it by default; useful when you spelunk app configs)
# chflags nohidden ~/Library 2>/dev/null || true

# ─── Dock ──────────────────────────────────────────────────────────────
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 46

# Minimized windows hide into the app icon (no separate dock slots)
defaults write com.apple.dock minimize-to-application -bool true

# Stop the dock filling with recently-used apps
# defaults write com.apple.dock show-recents -bool false

# ─── Screenshots ───────────────────────────────────────────────────────
# Defaults: dump to Desktop, PNG, with window shadow.
# mkdir -p "$HOME/Pictures/Screenshots"
# defaults write com.apple.screencapture location -string "$HOME/Pictures/Screenshots"
# defaults write com.apple.screencapture type -string "png"
# defaults write com.apple.screencapture disable-shadow -bool true

# ─── Hot corners ───────────────────────────────────────────────────────
# Action values: 2=Mission Control, 3=App Windows, 4=Desktop, 5=Screen Saver,
# 6=Disable Screen Saver, 10=Sleep Display, 11=Launchpad,
# 12=Notification Center, 13=Lock Screen, 14=Quick Note. 0 or 1 = no action.
# Modifier bitmask: 0=none, 131072=Shift, 262144=Control,
# 524288=Option, 1048576=Cmd.

# Top-left → Desktop (no modifier)
defaults write com.apple.dock wvous-tl-corner -int 4
defaults write com.apple.dock wvous-tl-modifier -int 0

# Top-right → Mission Control (no modifier)
defaults write com.apple.dock wvous-tr-corner -int 2
defaults write com.apple.dock wvous-tr-modifier -int 0

# ─── Trackpad ──────────────────────────────────────────────────────────
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true

# Three-finger drag (drag windows by pressing three fingers, no click)
defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true

# ─── apply ──────────────────────────────────────────────────────────────
killall Dock 2>/dev/null || true
killall Finder 2>/dev/null || true
killall SystemUIServer 2>/dev/null || true

echo "✓ macOS preferences applied."
echo "  Trackpad three-finger drag takes effect at next login."
