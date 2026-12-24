{ inputs, pkgs, pkgs-stable, ... }:

{
  imports = [ ];#./quickshell.nix ];


  programs = {
    hyprland = {
      enable = true;
      withUWSM = true;
    };
    waybar.enable = true;
  };

  services = {
    gvfs.enable = true;

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;
    };
  };

  # Docker
  virtualisation.docker = {
    enable = true;
  };
  users.users.eric.extraGroups = [ "docker" ];


  # gnome-keyring provides a D-Bus secret service so Electron apps (Jagex
  # Launcher, etc.) can use safeStorage for persisting credentials/keys.
  services.gnome.gnome-keyring.enable = true;

  environment.systemPackages = with pkgs; [
    deskflow
    blender
    brave
    chatterino2
    claude-code
    sox
    cliphist
    dbeaver-bin
    calibre
    deluge
    foot
    xdotool
    ghostty
    gowall
    grim
    tonearm
    teamspeak6-client
    normcap 
    wf-recorder
    hoppscotch
    httpie-desktop
    swayimg
    obs-studio
    element-desktop
    pkgs-stable.plex-mpv-shim
    nemo
    ffmpegthumbnailer
    hypridle
    neowall
    hyprlock
    hyprpicker
    inputs.zen-browser.packages."${pkgs.stdenv.hostPlatform.system}".twilight
    keepassxc
    bitwarden-cli
    rbw
    libnotify
    papirus-folders
    pipewire.jack
    playerctl
    pulseaudio
    pwvucontrol
    coppwr
    qpwgraph
    #rustdesk
    slurp
    # stirling-pdf — Gradle build fails in current nixpkgs (2026-08-27)
    #lxqt.pcmanfm-qt
    pcmanfm
    thunderbird
    fluxer-bin
    fluxer-canary-bin
    discord-canary
    vscode
    wl-clipboard
    wofi
    xdg-utils
  ];
}
