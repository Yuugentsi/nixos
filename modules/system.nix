{ config, lib, pkgs, user, ... }:

let
  autologin    = true;
  zram         = true;
  sudoPassword = false;

  getty = "${pkgs.util-linux}/sbin/agetty";
  login = config.services.getty.loginProgram;
in
{
  # ─── user ───
  users.users.${user} = {
    isNormalUser = true;
    description  = user;
    extraGroups  = [ "networkmanager" "wheel" "adbusers" ];
    shell        = pkgs.fish;
  };

  environment.localBinInPath       = true;
  security.sudo.wheelNeedsPassword = sudoPassword;

  # ─── autologin (tty1) ───
  systemd.services."getty@tty1" = lib.mkIf autologin {
    overrideStrategy        = "asDropin";
    serviceConfig.ExecStart = [
      ""
      "@${getty} agetty --login-program ${login} --autologin ${user} --noclear --keep-baud %I 115200,38400,9600 $TERM"
    ];
  };

  # ─── locale ───
  time.timeZone      = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap     = "br-abnt2";

  # ─── performance ───
  zramSwap = {
    enable        = zram;
    algorithm     = "zstd";
    memoryPercent = 50;
  };

  services.scx-loader = {
    enable               = true;
    config.default_sched = "scx_lavd";
  };

  systemd.oomd = {
    enableRootSlice  = true;
    enableUserSlices = true;
  };

  systemd.settings.Manager.DefaultTimeoutStopSec = "10s";

  services.fstrim.enable       = true;
  services.dbus.implementation = "broker";

  # ─── nix ───
  nixpkgs.config.allowUnfree = true;

  nix = {
    settings = {
      auto-optimise-store  = true;
      download-buffer-size = 262144000;
      http-connections     = 50;
      max-jobs             = "auto";
      cores                = 0;
      trusted-users        = [ "root" "@wheel" ];
    };

    gc = {
      automatic = true;
      dates     = "weekly";
      options   = "--delete-older-than 7d";
    };
  };

  # ─── misc ───
  services.envfs.enable = true;
  services.fwupd.enable = true;

  services.journald.settings.Journal.SystemMaxUse = "200M";

  documentation = {
    doc.enable   = false;
    info.enable  = false;
    nixos.enable = false;
  };

  # ─── power ───
  services.power-profiles-daemon.enable = true;
  services.thermald.enable              = true;

  # ─── boot ───
  boot = {
    kernelPackages = pkgs.linuxPackages_latest;
    loader = {
      timeout                  = 0;
      efi.canTouchEfiVariables = true;

      systemd-boot = {
        enable             = true;
        configurationLimit = 10;
      };
    };

    tmp.useTmpfs             = true;
    plymouth.enable          = false;
    consoleLogLevel          = 3;
    kernelParams             = [ "quiet" "udev.log_level=3" "nowatchdog" "8250.nr_uarts=0" ];
    blacklistedKernelModules = [ "iTCO_wdt" ];

    kernel.sysctl = {
      "fs.inotify.max_user_watches" = 524288;
      "vm.vfs_cache_pressure"       = 50;
    };
  };

  # ─── version ───
  system.stateVersion = "26.05";
}
