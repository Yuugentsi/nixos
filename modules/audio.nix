{ pkgs, ... }:

let
  bluetooth = true;
in
{
  # ─── pipewire ───
  services.pulseaudio.enable = false;
  security.rtkit.enable      = true;
  environment.systemPackages = [ pkgs.pulseaudio ];

  services.pipewire = {
    enable            = true;
    pulse.enable      = true;
    alsa.enable       = true;
    alsa.support32Bit = true;

    extraConfig.pipewire."92-low-latency"."context.properties" = {
      "default.clock.rate"        = 48000;
      "default.clock.quantum"     = 256;
      "default.clock.min-quantum" = 256;
      "default.clock.max-quantum" = 512;
      "default.clock.allowed-rates" = [ 44100 48000 88200 96000 ];
    };

    # no suspend
    wireplumber.extraConfig."51-no-suspend" = {
      "monitor.alsa.rules" = [{
        matches = [ { "node.name" = "~alsa_input.*"; } { "node.name" = "~alsa_output.*"; } ];
        actions.update-props."session.suspend-timeout-seconds" = 0;
      }];
      "monitor.bluez.rules" = [{
        matches = [ { "node.name" = "~bluez_input.*"; } { "node.name" = "~bluez_output.*"; } ];
        actions.update-props."session.suspend-timeout-seconds" = 0;
      }];
    };

    wireplumber.extraConfig."10-bluez"."monitor.bluez.properties" = {
      "bluez5.enable-sbc-xq"     = true;
      "bluez5.enable-msbc"       = true;
      "bluez5.enable-hw-volume"  = true;
      "bluez5.roles"             = [ "a2dp_sink" "a2dp_source" ];
      "bluez5.codecs"            = [ "ldac" "aac" "aptx_hd" "aptx" "sbc_xq" "sbc" ];
      "bluez5.a2dp.ldac.quality" = "hq";
    };
  };

  # ─── bluetooth ───
  hardware.bluetooth = {
    enable      = bluetooth;
    powerOnBoot = true;

    settings.General = {
      FastConnectable = true;
      Experimental    = true;
    };

    settings.Policy = {
      AutoEnable         = true;
      ReconnectAttempts  = 7;
      ReconnectIntervals = "1,2,4,8,16,32,64";
    };
  };

  services.blueman.enable           = bluetooth;
  systemd.user.services.obex.enable = false;
}
