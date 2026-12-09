{ pkgs, ... }:

let
  mpv = pkgs.mpv.override { scripts = [ pkgs.mpvScripts.mpris ]; };
in
{
  environment.systemPackages = with pkgs; [
    # python
    (python3.withPackages (ps: with ps; [
      aiohttp
      mutagen
      pillow
      requests
      rich
      watchdog
    ]))

    # apps
    kitty
    brave-origin
    mpv

    # hyprland
    hypridle
    hyprpaper
    hyprshot
    hyprsunset

    # desktop
    rofi
    udiskie
    adw-gtk3
    kdePackages.qtdeclarative
    kdePackages.qtimageformats

    # cli
    git
    yt-dlp
    ffmpeg
    aria2
    gallery-dl
    wl-clipboard
    wl-clip-persist
    cliphist
    playerctl
    brightnessctl
    imagemagick

    # misc
    fzf
    fd
    gh
    jq
    deno
    ffmpegthumbnailer
    nix-output-monitor
    ripgrep
    psmisc
    socat
    unzip
    zip
  ];
}
