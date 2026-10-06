{ config, lib, pkgs, ... }:

let
  unstable = import <nixos-unstable> {
    config = { allowUnfree = true; };
  };
in
{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot = {
    enable = true;
    editor = false;
    configurationLimit = 10;
  };
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 0;

  zramSwap.enable = true;

  nix.settings.allowed-users = [ "root" "@wheel" ];
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  nixpkgs.config.allowUnfree = true;

  networking.hostName = lib.mkDefault "gymhueck-pc01";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Berlin";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MESSAGES = "en_US.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  environment.variables.LANGUAGE = "en_US:en";

  services.xserver.xkb = {
    layout = "de";
    variant = "";
  };
  console.keyMap = "de";

  xdg.mime.defaultApplications = {
    "text/html" = [ "firefox.desktop" ];
    "application/xhtml+xml" = [ "firefox.desktop" ];
    "x-scheme-handler/http" = [ "firefox.desktop" ];
    "x-scheme-handler/https" = [ "firefox.desktop" ];
    "x-scheme-handler/about" = [ "firefox.desktop" ];
    "x-scheme-handler/unknown" = [ "firefox.desktop" ];
  };

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
    };
    defaultSession = "plasma";
    autoLogin = {
      enable = true;
      user = "gymhueck";
    };
  };

  services.desktopManager.plasma6.enable = true;

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    discover
    drkonqi
  ];

  systemd.user.services.panel-layout =
    let
      layoutScript = pkgs.writeText "panel-layout.js" ''
        var launchers = [
          "applications:firefox.desktop",
          "applications:org.kde.dolphin.desktop"
        ];

        var all = panels();
        for (var i = 0; i < all.length; i++) {
          var p = all[i];
          p.height = 34;

          var ids = p.widgetIds;
          for (var j = 0; j < ids.length; j++) {
            var w = p.widgetById(ids[j]);
            if (w.type === "org.kde.plasma.icontasks" ||
                w.type === "org.kde.plasma.taskmanager") {
              w.currentConfigGroup = ["General"];
              w.writeConfig("launchers", launchers);
              w.reloadConfig();
            }
          }

          p.locked = true;
        }
      '';
    in
    {
      description = "Configure and lock the Plasma panel";
      wantedBy = [ "graphical-session.target" ];
      after = [ "plasma-plasmashell.service" ];
      partOf = [ "graphical-session.target" ];
      path = [ pkgs.systemd pkgs.coreutils ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        for i in 1 2 3 4 5 6; do
          sleep 4
          if busctl --user call org.kde.plasmashell /PlasmaShell \
            org.kde.PlasmaShell evaluateScript s "$(cat ${layoutScript})"; then
            break
          fi
        done
      '';
    };

  systemd.user.services.apply-dark-colors = {
    description = "Apply the Breeze Dark color scheme";
    wantedBy = [ "graphical-session.target" ];
    after = [ "plasma-plasmashell.service" ];
    partOf = [ "graphical-session.target" ];
    path = [ pkgs.kdePackages.plasma-workspace ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      sleep 3
      plasma-apply-colorscheme BreezeDark
    '';
  };

  environment.etc."xdg/plasma-localerc".text = ''
    [Formats]
    LANG=de_DE.UTF-8

    [Translations]
    LANGUAGE=en_US:en
  '';

  environment.etc."xdg/kdeglobals".text = ''
    [General]
    ColorScheme=BreezeDark
    ShowIconsOnPushButtons=true

    [KDE]
    LookAndFeelPackage=org.kde.breezedark.desktop
    AnimationDurationFactor=0

    [Sounds]
    Enable=false
  '';

  environment.etc."xdg/powerdevilrc".text = ''
    [AC][Display]
    DimDisplayWhenIdle=false
    TurnOffDisplayWhenIdle=false

    [AC][SuspendAndShutdown]
    AutoSuspendAction=0

    [Battery][Display]
    DimDisplayWhenIdle=false
    TurnOffDisplayWhenIdle=false

    [Battery][SuspendAndShutdown]
    AutoSuspendAction=0

    [LowBattery][Display]
    DimDisplayWhenIdle=false
    TurnOffDisplayWhenIdle=false

    [LowBattery][SuspendAndShutdown]
    AutoSuspendAction=0
  '';

  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=false
    LockOnResume=false
  '';

  environment.etc."xdg/ksmserverrc".text = ''
    [General]
    confirmLogout=false
    loginMode=emptySession
  '';

  environment.etc."xdg/klaunchrc".text = ''
    [BusyCursorSettings]
    Bouncing=false
    Blinking=false

    [FeedbackStyle]
    BusyCursor=false
    TaskbarButton=false
  '';

  environment.etc."xdg/klipperrc".text = ''
    [General]
    MaxClipItems=3
    KeepClipboardContents=false
  '';

  environment.etc."xdg/krunnerrc".text = ''
    [Plugins]
    webshortcutsEnabled=false
    baloosearchEnabled=false
  '';

  environment.etc."xdg/baloofilerc".text = ''
    [Basic Settings]
    Indexing-Enabled=false
  '';

  services.printing = {
    enable = true;
    drivers = [ pkgs.gutenprint ];
  };

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  security.sudo.execWheelOnly = true;
  security.pam.services.su.requireWheel = false; # su possible

  users.users.gymhueck = {
    isNormalUser = true;
    description = "GymHueck";
    uid = 1000;
    extraGroups = [ ];
    packages = with pkgs; [
      kdePackages.kate
    ];
  };

  systemd.services.home-gymhueck-reset = {
    description = "Reset /home/gymhueck before the graphical session";
    wantedBy = [ "multi-user.target" ];
    before = [ "display-manager.service" ];
    path = [ pkgs.coreutils pkgs.findutils ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      stamp=/var/lib/home-gymhueck-reset.stamp

      if [ -e "$stamp" ] && [ -z "$(find "$stamp" -mtime +6)" ]; then
        exit 0
      fi

      if [ -d /home/gymhueck ]; then
        find /home/gymhueck -mindepth 1 -delete
      fi

      install -d -o gymhueck -g users -m 700 /home/gymhueck
      touch "$stamp"
    '';
  };

  systemd.user.services.browser-profile-reset = {
    description = "Reset browser state at session start";
    wantedBy = [ "default.target" ];
    path = [ pkgs.coreutils ];
    unitConfig.ConditionUser = "gymhueck";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      rm -rf \
        "$HOME/.mozilla" \
        "$HOME/.config/mozilla" \
        "$HOME/.cache/mozilla" \
        "$HOME/.config/BraveSoftware" \
        "$HOME/.cache/BraveSoftware"
    '';
  };

  programs.firefox = {
    enable = true;
    languagePacks = [ "de" ];
    preferencesStatus = "default";

    preferences = {
      "privacy.trackingprotection.enabled" = true;
      "privacy.trackingprotection.socialtracking.enabled" = true;
      "privacy.trackingprotection.emailtracking.enabled" = true;
      "privacy.donottrackheader.enabled" = true;

      "dom.security.https_only_mode" = true;
      "dom.security.https_only_mode_pbm" = true;

      "toolkit.telemetry.unified" = false;
      "toolkit.telemetry.archive.enabled" = false;
      "datareporting.healthreport.uploadEnabled" = false;
      "datareporting.policy.dataSubmissionEnabled" = false;
      "app.shield.optoutstudies.enabled" = false;

      "geo.enabled" = false;
      "browser.search.suggest.enabled" = false;
      "browser.tabs.closeWindowWithLastTab" = false;

      "sidebar.revamp" = true;
      "sidebar.verticalTabs" = false;

      "browser.startup.page" = 1;
      "browser.startup.homepage" = "about:blank";
      "browser.newtabpage.enabled" = false;

      "browser.newtabpage.activity-stream.showWeather" = false;
      "browser.newtabpage.activity-stream.showSponsored" = false;
      "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
      "browser.newtabpage.activity-stream.feeds.telemetry" = false;

      "browser.aboutwelcome.enabled" = false;
      "trailhead.firstrun.didSeeAboutWelcome" = true;
      "browser.startup.homepage_override.mstone" = "ignore";
      "browser.shell.checkDefaultBrowser" = false;
      "datareporting.policy.dataSubmissionPolicyBypassNotification" = true;
    };

    policies = {
      DisableFirefoxStudies = true;
      OverrideFirstRunPage = "";
      OverridePostUpdatePage = "";
      DontCheckDefaultBrowser = true;

      Homepage = {
        URL = "about:blank";
        StartPage = "homepage";
        Locked = true;
      };

      NewTabPage = false;
      DisableProfileImport = true;

      ManagedBookmarks = [
        { toplevel_name = "Schule"; }
        { name = "Scratch"; url = "https://scratch.mit.edu/"; }
        { name = "Microsoft 365"; url = "https://m365.cloud.microsoft/"; }
        { name = "Gymnasium Hückelhoven"; url = "https://www.gymnasium-hueckelhoven.de/"; }
        { name = "Logineon NRW LMS"; url = "https://167642.logineonrw-lms.de/"; }
        {
          name = "WebUntis";
          url = "https://gym-huckelhoven.webuntis.com/WebUntis/?school=gym-huckelhoven#/basic/login";
        }
      ];

      SearchEngines = {
        Add = [
          {
            Name = "DuckDuckGo";
            URLTemplate = "https://duckduckgo.com/?q={searchTerms}";
            Method = "GET";
            IconURL = "https://duckduckgo.com/favicon.ico";
            Alias = "ddg";
            Description = "DuckDuckGo Search";
          }
        ];
        Default = "DuckDuckGo";
      };

      ExtensionSettings = {
        "uBlock0@raymondhill.net" = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
        };
        #"78272b6fa58f4a1abaac99321d503a20@proton.me" = {
        #  installation_mode = "force_installed";
        #  install_url = "https://addons.mozilla.org/firefox/downloads/latest/proton-pass/latest.xpi";
        #};
      };

      DisableTelemetry = true;
      DisableAccounts = true;
      PasswordManagerEnabled = false;
      OfferToSaveLogins = false;
      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;
      TranslateEnabled = false;

      UserMessaging = {
        WhatsNew = false;
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        UrlbarInterventions = false;
        SkipOnboarding = true;
        MoreFromMozilla = false;
      };

      FirefoxHome = {
        Search = false;
        TopSites = false;
        SponsoredTopSites = false;
        Highlights = false;
        Stories = false;
        SponsoredStories = false;
        Locked = true;
      };
    };
  };

  environment.etc."brave/policies/managed/policies.json".text =
    builtins.toJSON {
      BraveRewardsDisabled = true;
      BraveWalletDisabled = true;
      BraveVPNDisabled = true;
      BraveAIChatEnabled = false;
      BraveNewsDisabled = true;
      BraveTalkDisabled = true;
      TorDisabled = true;

      BraveP3AEnabled = false;
      BraveStatsPingEnabled = false;
      BraveWebDiscoveryEnabled = false;

      PasswordManagerEnabled = false;
      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;
      SyncDisabled = true;
      BrowserSignin = 0;

      RestoreOnStartup = 4;
      RestoreOnStartupURLs = [ "about:blank" ];
      NewTabPageLocation = "about:blank";
      HomepageIsNewTabPage = false;
    };

  programs.vscode = {
    enable = true;
    package = unstable.vscode.override {
      commandLineArgs = "--password-store=basic";
    };
    extensions = with unstable.vscode-extensions; [
      marp-team.marp-vscode
      ms-python.python
      ms-python.vscode-pylance
      ms-toolsai.jupyter
      redhat.java
      vscjava.vscode-java-debug
      vscjava.vscode-java-dependency
      vscjava.vscode-java-test
      vscjava.vscode-maven
    ];
  };

  environment.systemPackages = with pkgs; [
    (unstable.brave.override {
      commandLineArgs = "--password-store=basic";
    })

    git
    jdk25
    maven

    (python3.withPackages (ps: [
      ps.pygame-ce
    ]))

    unstable.filius
    unstable.marp-cli
    unstable.opencode
    unstable.opencode-desktop

    unstable.vlc
    unstable.kdePackages.kdenlive
    unstable.xournalpp
    unstable.geogebra
    unstable.inkscape
    unstable.gimp
    unstable.libreoffice-qt6
    unstable.obs-studio

    unstable.hunspell
    unstable.hunspellDicts.de_DE
    unstable.hunspellDicts.de_AT
    unstable.hunspellDicts.de_CH
    unstable.hunspellDicts.en_US-large
    unstable.hunspellDicts.en_GB-large

    unstable.hyphen
    unstable.hyphenDicts.de_DE
    unstable.hyphenDicts.de_AT
    unstable.hyphenDicts.de_CH
    unstable.hyphenDicts.en_US
    unstable.hyphenDicts.en_GB
  ];

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    liberation_ttf
    fira-code
    fira-code-symbols
    jetbrains-mono
    nerd-fonts.jetbrains-mono
  ];

  system.stateVersion = "26.05";
}