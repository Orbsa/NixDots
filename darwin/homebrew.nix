{ ... }: {
  homebrew = {
    enable = true;
    global = { autoUpdate = true; };
    onActivation = {
      cleanup = "uninstall";
      autoUpdate = true;
      upgrade = true;
    };
    brews = [ "terminal-notifier"];
    casks = [
      "easy-move+resize"
      "proxy-audio-device"
      "json-viewer"
      "mongodb-compass"
      "bruno"
      "orion"
      "aldente"
      "ghostty"
      #"keepassxc"
      "macfuse"
      "hiddenbar"
      "dbeaver-community"
      "httpie-desktop"
      "meetingbar"
      "karabiner-elements"
      "eurkey"
      "tidal"
      "shottr"
      "the-unarchiver"
      "eul"
      "sf-symbols"
      "time-out"
      "raycast"
      "obsidian"
      "linear"
      "chatgpt"
      "displaylink"
    ];
    taps = [
      #"homebrew/bundle"
      #"homebrew/services"
      "FelixKratz/formulae"
      "nikitabobko/tap"
      "omnisharp/omnisharp-roslyn"
    ];
  };
}
