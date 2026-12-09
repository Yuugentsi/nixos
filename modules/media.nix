{ config, lib, pkgs, user, ... }:

let
  navidrome = false;
  jellyfin  = false;
  series    = true;

  home = config.users.users.${user}.home;

  # music
  musicFolder = "${home}/0/music";

  # series
  seriesFolder = "${home}/0/videos/series";
  seriesThumbs = "/var/cache/series-thumbs";
  seriesPort   = 8888;

  # scripts
  rescanScript = pkgs.writers.writePython3 "navidrome-rescan" { libraries = [ pkgs.python3Packages.watchdog ]; } ''
    import os
    import signal
    import subprocess
    import sys
    import threading
    from watchdog.events import FileSystemEventHandler
    from watchdog.observers import Observer

    DEBOUNCE_SECONDS = 5
    RETRY_SECONDS = 15
    pending = [None]


    def trigger_scan():
        send_scan_signal()
        threading.Timer(RETRY_SECONDS, send_scan_signal).start()


    def send_scan_signal():
        pid = subprocess.run(
            ["systemctl", "show", "-p", "MainPID", "--value", "navidrome"],
            capture_output=True, text=True,
        ).stdout.strip()
        if pid and pid != "0":
            os.kill(int(pid), signal.SIGUSR1)


    class Handler(FileSystemEventHandler):
        def on_any_event(self, event):
            if event.event_type in ("opened", "closed_no_write"):
                return
            if pending[0]:
                pending[0].cancel()
            pending[0] = threading.Timer(DEBOUNCE_SECONDS, trigger_scan)
            pending[0].start()


    observer = Observer()
    observer.schedule(Handler(), sys.argv[1], recursive=True)
    observer.start()
    observer.join()
  '';

  seriesThumbsScript = pkgs.writers.writePython3 "series-thumbs" { } ''
    import os
    import shutil
    import subprocess
    import sys

    SOURCE, TARGET, FFMPEG = sys.argv[1], sys.argv[2], sys.argv[3]
    VIDEO = (".mkv", ".mp4", ".avi", ".webm", ".mov", ".m4v")


    def grab(video, out):
        os.makedirs(os.path.dirname(out), exist_ok=True)
        for seek in ("120", "5", "0"):
            subprocess.run(
                [FFMPEG, "-v", "error", "-y", "-ss", seek, "-i", video,
                 "-frames:v", "1", "-vf", "scale=320:-2", "-q:v", "4", out],
                stdin=subprocess.DEVNULL,
            )
            if os.path.exists(out) and os.path.getsize(out) > 0:
                return


    for root, dirs, files in os.walk(SOURCE, topdown=False):
        dirs.sort()
        relative = os.path.relpath(root, SOURCE)
        out_dir = os.path.normpath(os.path.join(TARGET, relative))
        first = None
        for name in sorted(files):
            if name.lower().endswith(VIDEO):
                out = os.path.join(out_dir, name + ".jpg")
                if not os.path.exists(out):
                    grab(os.path.join(root, name), out)
                if first is None and os.path.exists(out):
                    first = out
        if first is None:
            for child in dirs:
                candidate = os.path.join(out_dir, child, ".folder.jpg")
                if os.path.exists(candidate):
                    first = candidate
                    break
        if first is not None:
            os.makedirs(out_dir, exist_ok=True)
            shutil.copyfile(first, os.path.join(out_dir, ".folder.jpg"))
  '';
in
{
  # ─── navidrome ───
  services.navidrome = {
    enable       = navidrome;
    user         = user;
    group        = "users";
    openFirewall = true;

    settings = {
      Address     = "0.0.0.0";
      MusicFolder = musicFolder;
    };
  };

  systemd.services.navidrome = lib.mkIf navidrome {
    serviceConfig.ProtectHome = lib.mkForce "tmpfs";
  };

  systemd.services.navidrome-rescan = lib.mkIf navidrome {
    wantedBy = [ "multi-user.target" ];
    after    = [ "navidrome.service" ];

    serviceConfig = {
      User      = user;
      ExecStart = "${rescanScript} ${musicFolder}";
      Restart   = "on-failure";
    };
  };

  # ─── jellyfin ───
  services.jellyfin = {
    enable       = jellyfin;
    user         = user;
    group        = "users";
    openFirewall = true;

    hardwareAcceleration = {
      enable = jellyfin;
      type   = "vaapi";
      device = "/dev/dri/renderD128";
    };
  };

  # ─── series ───
  services.nginx = {
    enable = series;
    user   = user;
    group  = "users";

    virtualHosts.series = {
      listen = [ { addr = "0.0.0.0"; port = seriesPort; } ];

      locations."/" = {
        root        = seriesFolder;
        extraConfig = ''
          autoindex on;
          autoindex_format json;
          dav_methods DELETE;
          limit_except GET HEAD {
            allow 192.168.100.0/24;
            deny all;
          }
        '';
      };

      locations."/.thumbs/".alias = "${seriesThumbs}/";
    };
  };

  systemd.services.nginx.serviceConfig = lib.mkIf series {
    ProtectHome    = lib.mkForce false;
    ReadWritePaths = [ seriesFolder ];
  };

  networking.firewall.allowedTCPPorts = lib.mkIf series [ seriesPort ];

  systemd.tmpfiles.rules = lib.mkIf series [
    "d ${seriesThumbs} 0755 ${user} users -"
    "d ${seriesFolder} 0755 ${user} users -"
  ];

  systemd.services.series-thumbs = lib.mkIf series {
    serviceConfig = {
      Type      = "oneshot";
      User      = user;
      Nice      = 19;
      ExecStart = "${seriesThumbsScript} ${seriesFolder} ${seriesThumbs} ${pkgs.ffmpeg}/bin/ffmpeg";
    };
  };

  systemd.timers.series-thumbs = lib.mkIf series {
    wantedBy              = [ "timers.target" ];
    timerConfig.OnBootSec = "2min";
  };
}
