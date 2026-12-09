{ lib, osConfig, ... }:

let
  audioEnabled = osConfig.services.pipewire.enable or false;
in {
  xdg.configFile = lib.mkIf audioEnabled {
    "yabridgectl/config.toml".text = ''
      plugin_dirs = [
        '/home/eric/.wine/drive_c/Program Files/Common Files',
        '/home/eric/.wine/drive_c/VST2',
        '/home/eric/.wine/drive_c/VST3',
      ]
      vst2_location = 'centralized'
      no_verify = false
      blacklist = []
    '';
  };
}
