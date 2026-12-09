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
    rofi

    # hyprland
    hypridle
    hyprpaper
    hyprshot
    hyprsunset

    # desktop
    adw-gtk3
    kdePackages.qtdeclarative
    kdePackages.qtimageformats
    udiskie

    # cli
    aria2
    brightnessctl
    cliphist
    deno
    fd
    ffmpeg
    ffmpegthumbnailer
    fzf
    gallery-dl
    imagemagick
    jq
    nix-output-monitor
    playerctl
    psmisc
    ripgrep
    socat
    unzip
    wf-recorder
    wl-clip-persist
    wl-clipboard
    yt-dlp
    zip
    gh
    git
    mpv
  ];
}
