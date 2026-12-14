# NixOS + Niri + iNiR UI Setup

Clean, reproducible Wayland desktop setup on **NixOS (Flakes)** — built with **Niri**, **iNiR**, **Qylock** (`sword` SDDM with Suspend/Hibernate), **SilentSDDM**, and **CachyOS** kernel tuning.

## Stack Overview
- **OS & Kernel:** NixOS (Flakes) + `linuxPackages_cachyos` (`7.3.8-cachyos`, `CONFIG_HZ=1000`, `MGLRU`)
- **Scheduling & Network:** `scx_lavd` (`sched_ext`), `ananicy-cpp` + `ananicy-rules-cachyos`, TCP `BBR` + `fq`, `zramSwap` (`zstd`)
- **Compositor & Shell:** [Niri](https://github.com/YaLTeR/niri) + [iNiR](https://github.com/LATAR-web/inir-nixos)
- **Login & Lockscreen:** SDDM (`kwin` Wayland) with [Qylock](https://github.com/Darkkal44/qylock) (`sword` theme, patched with Suspend & Hibernate) + [SilentSDDM](https://github.com/uiriansan/SilentSDDM)
- **Cursor & Icons:** `Nordzy-cursors-Dark` (obsidian variant) + `ColorFlow.Agresive.Color`
- **Desktop Plumbing (No Plasma Bloat):** `kwallet` / `ksecretd`, `kdeconnect`, `blueman`, `udisks2`, `gvfs`, `power-profiles-daemon`, `ydotool` (On-Screen Keyboard), `wf-recorder` (system-audio screen recording)

## Structure
- `nixos/` — `flake.nix`, `flake.lock`, sanitized `configuration.nix`, and `plymouth-themes/` *(bring your own `hardware-configuration.nix`)*
- `config/niri/config.d/` — Niri compositor config (`10`–`90`)
- `config/illogical-impulse/config.json` — Sanitized iNiR shell & widget layout
- `icons/Nordzy-cursors-Dark/` — Custom darkened XCursor theme
