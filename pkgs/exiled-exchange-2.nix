# Exiled Exchange 2 — Path of Exile 2 trade/price-check overlay.
# Upstream publishes only a Linux AppImage. Its AppRun forces
# --ozone-platform=x11, so on this Wayland desktop it runs under XWayland.
{ pkgs, lib, fetchurl, appimageTools }:

let
  pname = "exiled-exchange-2";
  version = "1.0.101";

  src = fetchurl {
    url =
      "https://github.com/Kvan7/Exiled-Exchange-2/releases/download/v${version}/Exiled-Exchange-2-${version}.AppImage";
    hash = "sha256-E55gNhB69Vp+oIWrlt+FNuCt+fD/Nq+kW8o3s0Tv254=";
  };

  appimageContents = appimageTools.extract { inherit pname version src; };
in appimageTools.wrapType2 {
  inherit pname version src;

  profile = "export APPIMAGE_EXTRACT_AND_RUN=1";

  # Supplemental set matching the other Electron AppImage in this tree
  # (pkgs/jagex-launcher.nix); everything else comes from appimageTools'
  # FHS defaults, which already cover X11/XTest/GBM/libsecret.
  extraPkgs = pkgs: with pkgs; [ libsecret nss mesa ];

  extraInstallCommands = ''
    install -Dm644 ${appimageContents}/${pname}.png \
      $out/share/pixmaps/${pname}.png

    install -Dm644 ${appimageContents}/${pname}.desktop \
      $out/share/applications/${pname}.desktop

    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-fail 'Exec=AppRun' 'Exec=${pname}'

    # Nix owns the version and the store path is read-only, so electron-updater
    # can neither download into nor replace the AppImage. Keep the packaged
    # entrypoint and put a launcher in front of it that disables updates.
    mv $out/bin/${pname} $out/bin/.${pname}-wrapped
    cat > $out/bin/${pname} <<EOF
    #!${pkgs.runtimeShell}
    exec "$out/bin/.${pname}-wrapped" --no-updates "\$@"
    EOF
    chmod +x $out/bin/${pname}
  '';

  meta = with lib; {
    description = "Path of Exile 2 trade and price-check overlay";
    homepage = "https://github.com/Kvan7/Exiled-Exchange-2";
    downloadPage = "https://github.com/Kvan7/Exiled-Exchange-2/releases";
    license = licenses.mit;
    sourceProvenance = with sourceTypes; [ binaryNativeCode ];
    mainProgram = "exiled-exchange-2";
    platforms = [ "x86_64-linux" ];
  };
}
