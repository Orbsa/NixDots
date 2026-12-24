# Deskflow 1.27 server on Hyprland: fall back to ext-data-control-v1
# when the xdg portal has no Clipboard interface (InputCapture v1).
# Patch 0001 from https://github.com/gogetwoo/deskflow-hyprland-clipboard
# plus the clipboard thread-safety fixes from gustawdaniel/deskflow
# commit 827de8389b7bb727c9d01bc0af166eb10945643b (macOS client tested).
#
# Nixpkgs' libportal is 0.9.1, which predates the Clipboard portal API
# (xdp_session_request_clipboard), so Deskflow must be built against 0.11.0
# for HAVE_LIBPORTAL_CLIPBOARD and the data-control fallback to compile in.
{ fetchFromGitHub, libportal, wayland-scanner }:

deskflow:
let
  libportal_0_11 = libportal.overrideAttrs (old: {
    version = "0.11.0";
    src = fetchFromGitHub {
      owner = "flatpak";
      repo = "libportal";
      rev = "0.11.0";
      hash = "sha256-9p1YniRgPxHGaV8hRwIyYaIrXDcXboq3kKHZ6xrJn70=";
    };
    patches = [ ];
  });
in (deskflow.override { libportal = libportal_0_11; }).overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [
    ./deskflow-wayland-data-control-clipboard.patch
    ./deskflow-data-control-thread-safety.patch
  ];
  nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ wayland-scanner ];
})
