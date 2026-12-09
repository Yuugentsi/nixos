{ ... }:

let
  sudoUser = builtins.getEnv "SUDO_USER";
  user     = if sudoUser != "" then sudoUser else abort "run nixos-rebuild via sudo";
in

{
  _module.args.user = user;

  imports = [
    ./hardware-configuration.nix
    ./modules/system.nix
    ./modules/network.nix
    ./modules/audio.nix
    ./modules/programs.nix
    ./modules/services.nix
    ./modules/packages.nix
    ./modules/media.nix
  ];
}
