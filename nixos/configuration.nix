# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, qylock ? null, silentsddm ? null, ... }:

let
  silentSddmPkg = silentsddm.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
    theme = "default-left";
  };
  keepQylockThemes = [
    "material-you-dark"
    "winter"
    "sword"
    "forest"
    "nier-automata"
    "last-of-us"
    "nothing"
  ];
  qylockKeepExpr = pkgs.lib.concatMapStringsSep " -o " (t: ''-name "${t}"'') keepQylockThemes;
  qylockBuilders = qylock.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  qylockSddmTrimmed = (qylockBuilders.mkSddmThemes { }).overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      find "$out/share/sddm/themes" -mindepth 1 -maxdepth 1 ! \( ${qylockKeepExpr} \) -exec rm -rf {} +
      substituteInPlace "$out/share/sddm/themes/sword/Main.qml" \
        --replace-fail $'            Text {\n                text: "Restart";' \
        $'            Text {\n                text: "Suspend"; color: "white"; opacity: 0.4; font.family: shurikenFont.name; font.pixelSize: 12 * s; font.letterSpacing: 1 * s\n                scale: suspMa.containsMouse ? 1.1 : 1.0; Behavior on opacity { NumberAnimation { duration: 150 } }\n                MouseArea { id: suspMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: parent.opacity = 0.9; onExited: parent.opacity = 0.4; onClicked: { if (typeof sddm !== "undefined") sddm.suspend() } }\n            }\n            Text {\n                text: "Hibernate"; color: "white"; opacity: 0.4; font.family: shurikenFont.name; font.pixelSize: 12 * s; font.letterSpacing: 1 * s\n                scale: hibMa.containsMouse ? 1.1 : 1.0; Behavior on opacity { NumberAnimation { duration: 150 } }\n                MouseArea { id: hibMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: parent.opacity = 0.9; onExited: parent.opacity = 0.4; onClicked: { if (typeof sddm !== "undefined") sddm.hibernate() } }\n            }\n            Text {\n                text: "Restart";'
    '';
  });
  qylockQsTrimmed = (qylockBuilders.mkQuickshell { defaultTheme = "sword"; }).overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      find "$out/share/qylock/themes" -mindepth 1 -maxdepth 1 ! \( ${qylockKeepExpr} \) -exec rm -rf {} +
    '';
  });
  nixos-mac-style-plymouth = pkgs.runCommand "nixos-mac-style-plymouth" {} ''
    mkdir -p $out/share/plymouth/themes/nixos-mac-style
    cp -r ${./plymouth-themes/nixos-mac-style}/* $out/share/plymouth/themes/nixos-mac-style/
    chmod -R u+w $out
    substituteInPlace $out/share/plymouth/themes/nixos-mac-style/nixos-mac-style.plymouth \
      --replace-fail "/usr/share/plymouth/themes/nixos-mac-style" "$out/share/plymouth/themes/nixos-mac-style"
  '';
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  services.flatpak.enable = true;
  services.tailscale.enable = true;
  networking.nameservers = [ "8.8.8.8" "1.1.1.1" ];
  # networking.search = [ "your-tailnet.ts.net" ];

  # Dynamic linker support for unpatched pre-compiled binaries (ESP-IDF toolchains, eim GUI, etc.)
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      zstd
      libusb1
      libxml2
      ncurses
      systemd
      openssl
      curl
      python3
      libffi
      glib
      gtk3
      cairo
      gdk-pixbuf
      webkitgtk_4_1
      libsoup_3
      pixman
      libgcrypt
      SDL2
      libslirp
    ];
  };

  # FUSE filesystem that populates /usr/bin and /bin with symlinks to all executables in PATH
  services.envfs.enable = true;

  # USB udev rules for hardware debugging adapters (ESP32-S3 USB-JTAG, ESP-Prog)
  services.udev.packages = [ pkgs.openocd ];

  # Grant input group access to raw IIO sensors (accelerometers, gyroscopes, magnetometers)
  services.udev.extraRules = ''
    KERNEL=="iio:device*", SUBSYSTEM=="iio", MODE="0660", GROUP="input"
  '';

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.bluetooth.settings.General.Experimental = true;
  systemd.services.bluetooth-unblock = {
    description = "Unblock Bluetooth rfkill on boot";
    after = [ "systemd-rfkill.service" ];
    before = [ "bluetooth.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.util-linux}/bin/rfkill unblock bluetooth";
    };
  };
  services.blueman.enable = true;
  services.gnome.gnome-keyring.enable = pkgs.lib.mkForce false;

  # Intel Hardware Video Acceleration (VA-API / QuickSync)
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      intel-vaapi-driver
      libvdpau-va-gl
    ];
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "*";
  };

  # 2-in-1 Convertible 360-Fold Tablet Mode Support (Dell Inspiron 13 5000 series)
  # Accelerometer & Gyroscope for automatic screen rotation (portrait/landscape)
  hardware.sensor.iio.enable = true;
  systemd.services.iio-sensor-proxy.wantedBy = [ "multi-user.target" ];

  # Enable uinput device support for virtual keyboards (Vboard)
  hardware.uinput.enable = true;

  # Dell Intel CPU Thermal Management & Power Profiles daemon
  services.thermald.enable = true;
  services.power-profiles-daemon.enable = true;

  # Desktop plumbing previously pulled in by Plasma (USB mounting, Trash/MTP, mDNS, location)
  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
  services.geoclue2.enable = true;

  # Touchpad & Touchscreen multi-touch gestures and palm rejection
  services.libinput.enable = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  zramSwap.enable = true;
  services.fstrim.enable = true;

  # Bootloader: UEFI systemd-boot (ESP mounted at /boot/efi).
  # canTouchEfiVariables = false is required so nixos-install succeeds when
  # invoked from a Legacy-BIOS boot; bootctl installs EFI/BOOT/BOOTX64.EFI.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  boot.loader.efi.canTouchEfiVariables = true;

  # CachyOS Kernel (via Chaotic-Nyx with binary cache)
  boot.kernelPackages = pkgs.linuxPackages_cachyos;
  services.scx = {
    enable = true;
    scheduler = "scx_lavd";
  };
  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };
  boot.kernel.sysctl = {
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  # Enable Hibernation (Resume from Swap)
  # boot.resumeDevice = "/dev/disk/by-uuid/YOUR-SWAP-UUID";

  # Plymouth Boot Splash Screen (Mirrored on both laptop and TV)
  boot.plymouth = {
    enable = true;
    theme = "nixos-mac-style";
    themePackages = [ nixos-mac-style-plymouth ];
  };
  boot.consoleLogLevel = 0;
  boot.initrd.kernelModules = [ "i915" ];
  boot.kernelModules = [ "intel_vbtn" "dell_wmi" "tcp_bbr" ];
  boot.kernelParams = [
    "quiet"
    "splash"
    "boot.shell_on_fail"
    "loglevel=3"
    "rd.systemd.show_status=false"
    "rd.udev.log_level=3"
    "udev.log_priority=3"
    "video=eDP-1:1920x1080@60"
    "video=HDMI-A-1:1920x1080@60"
  ];

  networking.hostName = "nixos"; # Define your hostname.

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_IN";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };

  # Wayland-only: no X server, no Plasma, no SDDM.
  services.xserver.enable = false;

  # Display Manager (SDDM + SilentSDDM + Qylock; no Plasma desktop)
  services.displayManager.sddm = {
    enable = true;
    wayland = {
      enable = true;
      compositor = "kwin";
    };
    theme = "sword";
    settings.Theme = {
      CursorTheme = "breeze_cursors";
      CursorSize = 24;
    };
    extraPackages = [
      qylockSddmTrimmed
      silentSddmPkg
      pkgs.qt6.qt5compat
      pkgs.qt6.qtmultimedia
      pkgs.qt6.qtsvg
    ];
  };
  services.displayManager.defaultSession = "niri";
  security.pam.services.sddm.enableKwallet = true;
  security.pam.services.login.enableKwallet = true;
  programs.kdeconnect.enable = true;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Niri + iNiR + Qylock quickshell lockscreen (7 favorite themes)
  programs.niri.enable = true;
  programs.inir = {
    enable = true;
    colorSync.enable = true;
    screenRecording.enable = true;
    hardware.brightnessControl = true;
    niri = {
      enable = true;
      autoDeployConfig = true;
    };
    audio.enable = true;
    desktop = {
      enable = true;
      displayManager = "sddm";
    };
  };

  # Electron and Chromium apps to run natively on Wayland; prevent inir-nixos from breaking Plasma Qt theme
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };
  environment.variables = {
    QT_QPA_PLATFORMTHEME = pkgs.lib.mkForce null;
    QT_STYLE_OVERRIDE = pkgs.lib.mkForce null;
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Define a user account.
  users.users.home = {
    isNormalUser = true;
    description = "Home";
    extraGroups = [ "networkmanager" "wheel" "dialout" "input" "uinput" ];
    packages = with pkgs; [
      kdePackages.kate
      kdePackages.discover
      kdePackages.systemsettings
      kdePackages.dolphin
      kdePackages.konsole
      kdePackages.ark
      kdePackages.okular
      kdePackages.gwenview
    ];
  };

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [
    (final: prev: {
      gnome-keyring = prev.emptyDirectory;
    })
  ];

  # Additional fonts and icon sets for desktop and flatpak apps
  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      font-awesome
      nerd-fonts.symbols-only
    ];
  };

  # List packages installed in system profile.
  environment.pathsToLink = [ "/libexec" ];
  environment.systemPackages = with pkgs; [
    kdePackages.kwallet
    kdePackages.kwallet-pam
    kdePackages.kwalletmanager
    kdePackages.breeze
    lf
    ffmpeg
    qt6.qtbase
    qt6.qtmultimedia
    qt6.qtwayland
    podman
    distrobox
    python3Packages.pygobject3
    python3Packages.python-uinput
    iio-sensor-proxy
    libiio
    (python3.withPackages (ps: with ps; [
      pip
      virtualenv
      pygobject3
      python-uinput
    ]))
    git
    wget
    cmake
    ninja
    ccache
    dfu-util
    bison
    flex
    gperf
    pkg-config
    libffi
    libusb1
    pkgs.wire-desktop
    xournalpp
    fastfetch
    darkly
    wl-clipboard
    brightnessctl
    playerctl
    kitty
    qylockQsTrimmed
    qylockSddmTrimmed
    silentSddmPkg
    vscode
    nil
    nixfmt
    nim
    odin
    ols
    wasmtime
    wabt
    binaryen
    renode
    verible
    surelog
    verilator
    yosys
    openfpgaloader
    ripgrep
    jq
    btop
    gh
    zig
  ];

  system.stateVersion = "25.11";
}
