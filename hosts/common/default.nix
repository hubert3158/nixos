# Common configuration shared by all hosts
{pkgs, ...}: let
  # versions + hashes come from packages/nvfetcher.toml, bumped by scripts/update-everything.sh
  sources = pkgs.callPackage ../../packages/_sources/generated.nix {};
  cocoindex = pkgs.callPackage ../../packages/cocoindex {inherit sources;};
  sigmap = pkgs.callPackage ../../packages/sigmap {inherit sources;};
  agent-desktop = pkgs.callPackage ../../packages/agent-desktop {inherit sources;};
  crafts = pkgs.callPackage ../../packages/storytold-craft {inherit sources;}; # gridcraft (prebuilt)
  nepali-fonts = pkgs.callPackage ../../packages/nepali-fonts {};
  raea = pkgs.callPackage ../../packages/raea {inherit sources;};
in {
  # ============================================================================
  # ENABLE ALL MODULES
  # ============================================================================

  # Boot configuration
  modules.boot = {
    enable = true;
    loader = "systemd-boot";
    configurationLimit = 20;
    # enableJProfiler set per-host (relaxes kernel hardening)
  };

  # Networking
  modules.networking = {
    enable = true;
    hostName = "nixos";
    enableNetworkManager = true;
    nameservers = ["1.1.1.1" "1.0.0.1" "8.8.8.8" "8.8.4.4"];
  };

  # Locale
  modules.locale = {
    enable = true;
    timeZone = "America/New_York";
    defaultLocale = "en_US.UTF-8";
  };

  # Users
  modules.users = {
    enable = true;
    username = "hubert";
    description = "hubert";
    extraGroups = ["networkmanager" "wheel" "docker" "wireshark" "postgres" "video"];
    defaultShell = pkgs.zsh;
  };

  # Security
  modules.security = {
    enable = true;
    enableRtkit = true;
    enablePolkit = true;
    enableGnomeKeyring = true;
    enableSmartcard = true;
  };

  # Nix settings
  modules.nix = {
    enable = true;
    enableFlakes = true;
    stateVersion = "24.11";
    gc.enable = true; # weekly, --delete-older-than 30d
  };

  # ============================================================================
  # DESKTOP MODULES
  # ============================================================================

  modules.desktop.sddm = {
    enable = true;
    enableXserver = true;
    xkbLayout = "us";
  };

  modules.desktop.hyprland = {
    enable = true;
    withUWSM = true;
  };

  modules.desktop.i3.enable = true;

  # ============================================================================
  # HARDWARE MODULES
  # ============================================================================

  modules.hardware.audio = {
    enable = true;
    enableAlsa = true;
    enableAlsa32Bit = true;
    enablePulse = true;
    enableJack = true;
  };

  modules.hardware.bluetooth.enable = true;

  modules.hardware.graphics = {
    enable = true;
    enableVdpau = true;
  };

  # ============================================================================
  # SERVICES MODULES
  # ============================================================================

  modules.services.docker.enable = true;

  modules.services.postgresql = {
    enable = true;
    package = pkgs.postgresql_15;
    # localhost-only listen + default pg_hba (module defaults)
  };

  modules.services.openssh.enable = true;
  modules.services.flatpak.enable = true;
  modules.services.appimage.enable = true;
  modules.services.printing.enable = true;
  modules.services.thunar.enable = true;
  # cloudflared is enabled per-host (tunnel id/hostname live in the host config)

  # ============================================================================
  # DEVELOPMENT MODULES
  # ============================================================================

  modules.development.languages = {
    enable = true;
    enableNode = true;
    enablePython = true;
    enableGo = true;
    enableRust = true;
    enableJava = true;
    enableC = true;
  };

  modules.development.tools = {
    enable = true;
    enableLSP = true;
    enableFormatters = true;
    enableDebuggers = true;
    enableNeovim = true;
    enableTerraform = true;
    enableWireshark = true;
    enablePrisma = true;
  };

  # ============================================================================
  # ADDITIONAL SYSTEM CONFIGURATION
  # ============================================================================

  # Enable shells
  programs.zsh.enable = true;
  programs.fish.enable = true;
  programs.tmux.enable = true;
  # KDE Connect: file sending + clipboard sync with the Windows machine (and phones).
  # Opens its firewall range, TCP+UDP 1714-1764. Daemon + tray: modules/home-manager/desktop/kdeconnect.nix
  programs.kdeconnect.enable = true;
  # Blip: send files to people/devices over the internet (no LAN needed).
  # Autostarts in the background at login via XDG autostart (uwsm runs it).
  programs.blip.enable = true;

  # Steam
  programs.steam.enable = true;

  # Disable command-not-found (using nix-index instead)
  programs.command-not-found.enable = false;

  # NetworkManager applet
  programs.nm-applet.enable = true;

  # Fonts
  fonts.fontDir.enable = true;

  # Anything asking fontconfig for generic "monospace" (GTK inspectors, some
  # Electron apps, fallback CSS) gets Maple Mono instead of DejaVu
  fonts.fontconfig.defaultFonts = {
    monospace = [ "Maple Mono NF" "JetBrainsMono Nerd Font" ];
  };

  fonts.packages = with pkgs; [
    # Maple Mono NF — primary terminal/UI mono (Himal, docs/THEME.md)
    maple-mono.NF
    nerd-fonts.fira-code
    nerd-fonts.jetbrains-mono
    corefonts
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    liberation_ttf
    fira-code
    fira-code-symbols
    mplus-outline-fonts.githubRelease
    dina-font
    proggyfonts
    nepali-fonts # legacy Preeti-encoded ARAP fonts, fetched by pinned hash
  ];

  # Additional system packages not covered by modules
  environment.systemPackages = with pkgs; [
    # Terminals: kitty/wezterm/ghostty are home-manager modules
    kitty.terminfo

    # File managers: ranger + yazi (yazi via home-manager module)
    kdePackages.breeze-icons # icon theme for Qt apps
    ranger

    # Media & documents
    ffmpeg
    flameshot
    typst
    tinymist
    jupyter
    cht-sh

    # Misc tools
    asciinema
    asciinema-agg
    gnome-multi-writer
    graphicsmagick
    git-credential-manager
    tesseract
    poppler
    poppler-utils
    ntp
    w3m
    wikiman
    tealdeer
    postman
    networkmanagerapplet
    miller
    # kdePackages.kdenlive
    inetutils
    gopass

    # IDE (heavy Java IDEs live behind modules.packages.enableJetbrains)
    dbeaver-bin

    # Communication
    slack

    # Other
    qpdf
    usbutils
    balena-cli
    zsh-powerlevel10k
    zellij

    awscli2
    # antigravity
    libmaxminddb
    # claude-desktop-fhs  # disabled: upstream patches (aaddrick) fail against Claude Desktop 1.9659.2 — addTrustedFolder anchor + #412 spawn regex no longer match. Re-enable when aaddrick/claude-desktop-debian updates.

    # AI / Claude Code tooling — replaces previous npm-global installs.
    claude-code # @anthropic-ai/claude-code CLI
    claude-powerline # Claude Code statusline; config in home-manager-config-files/claude
    cocoindex # incremental indexing engine for agents (Python+Rust)
    sigmap # AI context engine CLI (gen-context / gen-project-map)
    agent-desktop # computer use for AI agents via AT-SPI (custom pkg, prebuilt binaries)
    crafts.gridcraft # storytold spreadsheet — nixpkgs lags far behind, prebuilt tarball instead
    raea # Render Anything Engine (React/TS -> video/3D/games on the GPU); prebuilt canary tarball
    blender # raea's asset workshop (`raea blender run`, headless); raea finds it on PATH; cached
    bun # raea's mocap retarget script (sdk/raea/tools/retarget.ts) runs under bun
  ];

  # raea's agent skill, matched to the installed version (what its `curl | sh`
  # installer would copy into ~/.claude/skills by hand).
  home-manager.users.hubert.home.file.".claude/skills/raea".source = "${raea}/share/raea/skills/raea";

  # Environment shells
  environment.shells = with pkgs; [zsh];

  # ============================================================================
  # SYSTEM MAINTENANCE & PERFORMANCE
  # ============================================================================

  # Compressed RAM swap — the work machine has no disk swap at all;
  # without this a single OOM kills the session.
  zramSwap = {
    enable = true;
    memoryPercent = 100;
  };

  # VM tuning for zram-primary swap (kernel-doc / Pop!_OS values):
  # zram has no seek penalty, so swap early and cheap instead of
  # stalling on reclaim; page-cluster 0 kills the 8-page readaround.
  boot.kernel.sysctl = {
    "vm.page-cluster" = 0;
    "vm.swappiness" = 180;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    # vite + IDEs + browsers exhaust the default 524288 watcher ceiling
    "fs.inotify.max_user_watches" = 1048576;
    "fs.inotify.max_user_instances" = 1024;
  };

  # Kill the biggest memory hog before the kernel OOM-kills the session
  # (the work machine swaps to zram only — no disk swap to absorb spikes)
  services.earlyoom.enable = true;

  # Accessibility bus — agent-desktop reads apps through AT-SPI. When disabled,
  # NixOS also sets NO_AT_BRIDGE=1 and GTK_A11Y=none, hiding GTK apps from it.
  services.gnome.at-spi2-core.enable = true;

  # Periodic SSD TRIM
  services.fstrim.enable = true;

  # Don't let /tmp accumulate across boots
  boot.tmp.cleanOnBoot = true;

  # Skip rebuilding the NixOS options manual — it regenerates whenever
  # custom module options change (often, in this repo)
  documentation.nixos.enable = false;
}
