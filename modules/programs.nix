{ pkgs, ... }:

{
  # ─── hyprland ───
  programs.hyprland.enable = true;
  programs.hyprlock.enable = true;

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  xdg.portal = {
    enable       = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.hyprland.default = [ "hyprland" "gtk" ];
  };

  # ─── programs ───
  programs.fish.enable    = true;
  # programs.firefox.enable = true;
  programs.direnv.enable  = true;
  programs.nix-ld.enable  = true;

  # ─── files ───
  programs.thunar = {
    enable  = true;
    plugins = with pkgs; [
      thunar-media-tags-plugin
      # thunar-archive-plugin
      # thunar-volman
    ];
  };

  programs.xfconf.enable  = true;
  services.gvfs.enable    = true;
  services.tumbler.enable = true;

  # ─── theme ───
  programs.dconf.enable = true;

  qt = {
    enable        = true;
    platformTheme = "gnome";
    style         = "adwaita-dark";
  };

  # ─── android ───
  imports = [
    ({ lib, pkgs, ... }:
      let
        enable   = true;
        emulator = false;
        ndk      = false;

        api        = "35";
        buildTools = "35.0.0";
        jdk        = pkgs.jdk21_headless;
        sdk        = "/etc/android-sdk";

        android = pkgs.androidenv.composeAndroidPackages {
          platformVersions    = [ api ];
          buildToolsVersions  = [ buildTools ];
          includeEmulator     = emulator;
          includeSystemImages = emulator;
          includeNDK          = ndk;
          includeSources      = false;
        };
      in
      lib.mkMerge [
        { users.groups.adbusers = { }; }

        (lib.mkIf enable {
          nixpkgs.config.android_sdk.accept_license = true;

          environment.systemPackages = with pkgs; [
            android.androidsdk
            android-tools
            jdk
            gcc
            jdt-language-server
          ];

          environment.etc."android-sdk".source = "${android.androidsdk}/libexec/android-sdk";

          environment.variables = {
            JAVA_HOME        = jdk.home;
            ANDROID_HOME     = sdk;
            ANDROID_SDK_ROOT = sdk;
          };
        })
      ])
  ];

  # ─── fonts ───
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    nerd-fonts.space-mono
    jetbrains-mono
  ];

  fonts.fontconfig.defaultFonts = {
    sansSerif = [ "SpaceMono Nerd Font Propo" "Noto Sans" ];
    serif     = [ "SpaceMono Nerd Font Propo" "Noto Serif" ];
    monospace = [ "SpaceMono Nerd Font Mono" "Noto Sans Mono" ];
    emoji     = [ "Noto Color Emoji" ];
  };
}
