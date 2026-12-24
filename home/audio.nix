{ lib, pkgs, osConfig, ... }:

let
  audioEnabled = osConfig.services.pipewire.enable or false;
  reaperMcpServer = pkgs.callPackage ../pkgs/reaper-mcp-server.nix { };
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
    # ReaScript entry for reapy's distant API. Stable path so reaper-kb.ini
    # never points at a garbage-collectable store path.
    "REAPER/Scripts/activate_reapy_server.py" = {
      force = true;
      source = "${reaperMcpServer}/share/reaper/activate_reapy_server.py";
    };
  };
}
