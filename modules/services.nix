{ config, lib, pkgs, user, ... }:

let
  ssh      = true;
  samba    = false;
  password = "1111";

  home = config.users.users.${user}.home;
in
{
  # ─── storage ───
  services.udisks2.enable = true;

  # ─── ssh ───
  services.openssh = {
    enable                   = ssh;
    settings.PermitRootLogin = "no";
  };

  systemd.services.sshd.wantedBy = lib.mkForce [ ];

  systemd.services.sshtoggle-restore = lib.mkIf ssh {
    wantedBy = [ "multi-user.target" ];
    unitConfig.ConditionPathExists = "/var/lib/sshtoggle/on";

    serviceConfig = {
      Type      = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemctl start --no-block sshd.service";
    };
  };

  # ─── samba ───
  services.samba = {
    enable       = samba;
    openFirewall = true;

    settings.global = {
      "server string"       = "nixos";
      "map to guest"        = "never";
      "server min protocol" = "SMB2";
    };

    settings.samba = {
      path             = "${home}/samba";
      browseable       = "yes";
      "read only"      = "no";
      "valid users"    = user;
      "force user"     = user;
      "create mask"    = "0644";
      "directory mask" = "0755";
    };
  };

  services.samba-wsdd = {
    enable       = samba;
    openFirewall = true;
  };

  system.activationScripts.sambaPassword = lib.mkIf samba ''
    printf '%s\n%s\n' ${password} ${password} | ${pkgs.samba}/bin/smbpasswd -s -a ${user} >/dev/null
  '';
}
