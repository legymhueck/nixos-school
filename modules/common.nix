# Shared configuration for every school machine.
#
# Per-machine hardware (disks, filesystems, initrd modules) comes from
# hardware/pcNN.nix via the flake. The hostname comes from the flake too.
# Nothing in this file may reference a specific machine.

{ config, pkgs, nixpkgs-unstable, ... }:

let
  # Pinned flake input instead of the nixos-unstable channel.
  # `system` must be explicit: pure flake evaluation has no
  # builtins.currentSystem.
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = config.nixpkgs.config;
  };

  # Verified against nixpkgs-unstable: the add-on id and download URL come
  # from Mozilla's AMO API, and the URL was confirmed to serve a valid XPI
  # (Proton Pass 1.41.1). Using the numeric AMO id means this always tracks
  # the current release rather than pinning a version.
  protonPassAddonId = "78272b6fa58f4a1abaac99321d503a20@proton.me";
  protonPassInstallUrl =
    "https://addons.mozilla.org/firefox/downloads/latest/2785662/latest.xpi";
in
{
  imports = [
    # The hardware file is passed in by flake.nix.
  ];

  programs.nix-ld.enable = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Allow unfree packages (Brave is unfree).
  nixpkgs.config.allowUnfree = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  time.timeZone = "Europe/Berlin";
  i18n.defaultLocale = "de_DE.UTF-8";

  networking.networkmanager.enable = true;

  services.xserver.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  services.xserver.xkb = {
    layout = "de";
    variant = "";
  };
  console.keyMap = "de";

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Login account. No password is set here on purpose: a plaintext password
  # must not live in this repository. Either set a hashedPassword below (same
  # login on every machine, hash is safe to commit) or run `passwd m` after
  # the first boot on each machine.
  users.users."m" = {
    isNormalUser = true;
    description = "m";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    # hashedPassword = "$y$...";  # generate with: mkpasswd
  };

  fonts.packages = with pkgs; [
    jetbrains-mono
  ];

  # Firefox with the Proton Pass extension force-installed. The school
  # machines use the browser extension only, so the native app is
  # deliberately not in the package list.
  programs.firefox = {
    enable = true;
    policies = {
      ExtensionSettings."${protonPassAddonId}" = {
        installation_mode = "force_installed";
        install_url = protonPassInstallUrl;
      };
      DontCheckDefaultBrowser = true;
    };
  };

  environment.systemPackages =
    (with pkgs; [
      git # required by the nix flake CLI itself to read sources and update locks
    ])
    ++ (with unstable; [
    opencode
    python3
    openjdk
    marp-cli
    typst
    typstyle
    typst-live
    tinymist
    doublecmd
    fzf
    bat
    btop
    filius
    brave

    (vscode-with-extensions.override {
      vscode = vscode;
      vscodeExtensions = [
        # Slides
        vscode-extensions.marp-team.marp-vscode
        # Java: the "Java Platform Extension" moved from the vscode org to
        # vscjava, so the old vscode.java-pack name no longer resolves.
        vscode-extensions.vscjava.vscode-java-pack
        vscode-extensions.redhat.java
        # Markdown
        vscode-extensions.yzhang.markdown-all-in-one
        vscode-extensions.ritwickdey.liveserver
        # The publisher lowercased: DavidAnson -> davidanson.
        vscode-extensions.davidanson.vscode-markdownlint
        # Python. The "Python Extension Pack" is not packaged, so its
        # contents are listed individually instead.
        vscode-extensions.ms-python.python
        vscode-extensions.ms-python.vscode-python-envs
        vscode-extensions.ms-python.debugpy
        vscode-extensions.ms-python.vscode-pylance
        vscode-extensions.ms-python.flake8
        vscode-extensions.ms-python.isort
        vscode-extensions.ms-python.black-formatter
        vscode-extensions.ms-python.mypy-type-checker
        vscode-extensions.ms-python.pylint
        # Linting and Typst
        vscode-extensions.charliermarsh.ruff
        vscode-extensions.myriad-dreamin.tinymist
      ];
    })
  ]);

  # Konsole profile with JetBrains Mono NL 14 as default.
  system.activationScripts.konsoleProfile = ''
    d=/home/m/.local/share/konsole
    install -d -m 0700 -o m -g users "$d"
    ln -sfn ${../konsole/JetBrains.profile} "$d/JetBrains.profile"
    c=/home/m/.config
    r=$c/konsolerc
    install -d -m 0700 -o m -g users "$c"
    if ! grep -qs '^DefaultProfile=' "$r"; then
      { printf '[Desktop Entry]\nDefaultProfile=JetBrains.profile\n\n'
        cat "$r" 2>/dev/null || true
      } > "$r.new"
      cat "$r.new" > "$r"
      rm -f "$r.new"
      chown m:users "$r"
      chmod 0600 "$r"
    fi
  '';

  # Deploy the tracked ~/.bashrc for m as a symlink into the Nix store.
  # Unlike application configs, bash never rewrites its startup files, so
  # linking a read-only file is safe here.
  system.activationScripts.userBashrc = ''
    f=/home/m/.bashrc
    ln -sfn ${../home-m/.bashrc} "$f"
    chown -h m:users "$f"
  '';

  system.stateVersion = "26.05";
}
