{ inputs, pkgs, config, lib, ... }:

{
  _module.args.username = "eric";

  imports = [
    ./common.nix
    ./enix-hardware.nix
    ../modules/gaming.nix
    ../modules/runelite.nix
    ../modules/nvidia.nix
    inputs.nelko.nixosModules.default
    ../modules/headless.nix
    ../modules/beszel.nix
    ../modules/uxplay.nix
    inputs.sc0710.nixosModules.default
    #../modules/virtualisation.nix
    #../modules/vfio.nix
  ];

  # Hardware-specific packages for this host
  environment.systemPackages = with pkgs; [
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.omp
    (import ../pkgs/jagex-launcher.nix {
      inherit pkgs lib;
      inherit (pkgs) fetchurl appimageTools;
    })
    (import ../pkgs/exiled-exchange-2.nix {
      inherit pkgs lib;
      inherit (pkgs) fetchurl appimageTools;
    })
    android-tools
    lm_sensors
    coolercontrol.coolercontrold
    coolercontrol.coolercontrol-gui
    naps2
  ];

  # Brother DS-640 document scanner (brscan5; brscan4 truncates pages)
  hardware.sane.enable = true;
  hardware.sane.brscan5.enable = true;

  # This nixpkgs pin predates the brscan5 fixes that landed with 1.8.1:
  # `sane.nix` requires `passthru.saneBackendNames` for extra backends, and
  # brscan5's RUNPATH must include its own bundled LxBs* libraries, since
  # sane.nix no longer puts `/etc/sane-libs` on LD_LIBRARY_PATH either.
  nixpkgs.overlays = [
    (final: prev: {
      brscan5 = prev.brscan5.overrideAttrs (old: {
        passthru = (old.passthru or { }) // {
          saneBackendNames = [ "brother5" ];
        };
        postInstall = (old.postInstall or "") + ''
          for file in $out/opt/brother/scanner/brscan5/*.so.* \
                      $out/opt/brother/scanner/brscan5/brscan_[cg]netconfig; do
            if ! test -L "$file"; then
              patchelf --add-rpath $out/opt/brother/scanner/brscan5 "$file"
            fi
          done
        '';
      });
    })
    (final: prev: {
      deskflow = (import ../pkgs/deskflow-hyprland-clipboard.nix {
        inherit (final) fetchFromGitHub libportal wayland-scanner;
      }) prev.deskflow;
    })
    (final: prev: {
      # nixpkgs pins beta5.2, whose download URL upstream removed; current
      # release is beta5.3.
      teamspeak6-client = prev.teamspeak6-client.overrideAttrs (_: {
        version = "6.0.0-beta5.3";
        src = prev.fetchurl {
          url = "https://files.teamspeak-services.com/pre_releases/client/6.0.0-beta5.3/teamspeak-client.tar.xz";
          hash = "sha256-huSjPe8suSKbhvvaNLsRKYVfu76YcM6oIUGZFL83jTU=";
        };
      });
    })
  ];

  # Scanner + capture-card access for this host's user
  users.users.eric.extraGroups = [ "scanner" "lp" "video" ];

  # Elgato 4K60 Pro MK.2 (12ab:0710 / 1cfa:000e). MK.2 needs no ECP5
  # firmware; the module builds against boot.kernelPackages and loads at boot.
  hardware.sc0710.enable = true;

  # Keep P010 on the host copy path and do not auto-switch to BGR24/tonemap:
  #   zero_copy=0   P010 unpacking needs the gather/copy path
  #   sw_tonemap=0  P010 carries BT.2020/PQ untouched
  #   hdr_bgr24=0   an app explicitly selects P010 instead
  #   color_deep=2  auto: request 10-bit when HDMI is HDR
  boot.extraModprobeConfig = ''
    options sc0710 sw_tonemap=0 hdr_bgr24=0 zero_copy=0 color_deep=2
  '';

  # Persist critical runtime state across ZFS rollback
  systemd.tmpfiles.rules = [
    "d /persist/var/lib/tailscale 0755 root root -"
    "L /var/lib/tailscale - - - - /persist/var/lib/tailscale"
    # BlueZ stores link keys (i.e. pairings) here. Without this, every boot's
    # `zfs rollback -r zpool/root@blank` erases them, so BT devices come back
    # as "Paired: yes / Bonded: no". BlueZ's input plugin then refuses the HID
    # connection (ClassicBondedOnly defaults to true since the CVE-2023-45866
    # fix):
    #   hidp_add_connection() Rejected connection from !bonded device
    # Nothing else creates /dev/input/event* for the pad, so Steam sees nothing.
    "d /persist/var/lib/bluetooth 0700 root root -"
    "L /var/lib/bluetooth - - - - /persist/var/lib/bluetooth"
    # plocate's DB. /var/cache is on the rolled-back root dataset, so without
    # this every reboot drops the index and `locate` returns nothing until the
    # 02:15 timer fires. updatedb cannot write *through* the symlink: it builds
    # the DB as an O_TMPFILE in dirname(--output), then unlinks --output and
    # links the new inode in its place, so a symlinked output path is replaced
    # by a regular file on the ephemeral root. It therefore writes straight to
    # /persist (services.locate.output below) and clients reach it via this.
    "d /persist/var/cache 0755 root root -"
    "L /var/cache/locatedb - - - - /persist/var/cache/locatedb"
  ];

  # Keep the locate database on /persist. The NixOS module derives the
  # service's ReadWritePaths from dirOf output, which is what lets updatedb
  # write inside the unit's ReadOnlyPaths=/ sandbox.
  services.locate.output = "/persist/var/cache/locatedb";

  # systemd StateDirectory=tailscale chokes on the symlink above
  systemd.services.tailscaled.serviceConfig.StateDirectory = lib.mkForce "";
  # bluetooth.service ships StateDirectory=bluetooth and needs the same (systemd
  # cannot mkdir through the symlink). But that unit also runs with
  # ProtectSystem=strict, and StateDirectory was its ONLY writable path — blanking
  # it makes the whole namespace read-only, so every pairing/bond write fails:
  #   store_device_info_cb() Unable set contents for .../cache/...: Read-only file system
  # Grant the real store explicitly instead.
  systemd.services.bluetooth.serviceConfig = {
    StateDirectory = lib.mkForce "";
    ReadWritePaths = [ "/persist/var/lib/bluetooth" ];
  };

  # CoolerControl tries to manage plugin services by writing unit files to
  # /etc/systemd/system (read-only on NixOS). Disable its service manager.
  systemd.services.coolercontrold.serviceConfig.Environment =
    [ "CC_SERVICE_MANAGER=off" ];

  # Desktop console convenience. Deliberately kept out of hosts/common.nix so
  # the headless host (thinix), which shares that module, never autologins.
  services.getty.autologinUser = "eric";

  services.nelko-pl70e = {
    enable = true;
    macAddress = "DC:0D:30:5A:A7:F5";
  };

  networking = {
    hostName = "enix";
    hostId = "6241ca71";
    interfaces.enp4s0 = {
      ipv4.addresses = [{
        address = "10.0.1.7";
        prefixLength = 23;
      }];
    };
    defaultGateway = {
      address = "10.0.0.1";
      interface = "enp4s0";
    };
    # VyOS (10.0.0.1) is the LAN resolver: authoritative for
    # orbsa.net/ericbell.dev/thyrsos.tv, forwards everything else.
    # Was [ "10.0.0.1" "1.1.1.1" ] — resolved stuck on 1.1.1.1 and
    # bypassed the authoritative orbsa.net records (public IP has no
    # port-forwards, so the panel was unreachable by name).
    nameservers = [ "10.0.0.1" ];
    # Deskflow (barrier protocol) server listens on TCP 24800.
    firewall.allowedTCPPorts = [ 24800 ];
  };

  # ── Secrets (agenix) ────────────────────────────────────────────
  age.identityPaths = [ "/persist/etc/ssh/ssh_host_ed25519_key" ];

  # eric's login password hash. Kept out of the tree — this repo is public.
  age.secrets.eric-password-hash = {
    file = ../secrets/eric-password-hash.age;
  };
  users.users.eric.hashedPasswordFile =
    config.age.secrets.eric-password-hash.path;

  # Generate persistent SSH host keys on first boot so agenix can
  # decrypt secrets after ZFS rollback.
  system.activationScripts.sshHostKeys = {
    text = ''
      install -m 700 -d /persist/etc/ssh
      if [ ! -f /persist/etc/ssh/ssh_host_ed25519_key ]; then
        ${pkgs.openssh}/bin/ssh-keygen -t ed25519 \
          -f /persist/etc/ssh/ssh_host_ed25519_key -N "" \
          -C "root@${config.networking.hostName}"
        ${pkgs.openssh}/bin/ssh-keygen -t rsa \
          -f /persist/etc/ssh/ssh_host_rsa_key -N "" \
          -C "root@${config.networking.hostName}"
      fi
      for key in ssh_host_ed25519_key ssh_host_rsa_key; do
        for ext in "" ".pub"; do
          t=/etc/ssh/$key$ext
          s=/persist/etc/ssh/$key$ext
          if [ ! -L "$t" ] || [ "$(readlink "$t")" != "$s" ]; then
            rm -f "$t"
            ln -s "$s" "$t"
          fi
        done
      done
    '';
  };

  # Persist machine-id so license activations (Bitwig, etc.) survive
  # ZFS rollback. Systemd reads this before activation runs, so the
  # symlink only takes effect on the next boot after the @blank
  # snapshot is updated.
  system.activationScripts.machineId = {
    text = ''
      if [ ! -f /persist/etc/machine-id ]; then
        cp /etc/machine-id /persist/etc/machine-id
      fi
      if [ ! -L /etc/machine-id ] || [ "$(readlink /etc/machine-id)" != /persist/etc/machine-id ]; then
        rm -f /etc/machine-id
        ln -s /persist/etc/machine-id /etc/machine-id
      fi
    '';
  };

  home-manager = { users = { "eric" = import ../home/desktop.nix; }; };
  # ── Beszel Agent ──────────────────────────────────────────────────
  my.beszel = {
    enable = true;
    enableGpu = true;
    key =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA2l2VPJakeA9vf5Ljsab0iPAOJbSR7w3Ji4qYvllB+1";
  };

  # Audio-only AirPlay receiver (macOS/iOS → this host's PipeWire "airplay" sink).
  # One client per endpoint, so two endpoints for simultaneous Mac + iPhone.
  my.uxplay = {
    enable = true;
    instances = [
      { name = "enix AirPlay"; }
      {
        name = "enix AirPlay 2";
        mac = "02:41:08:00:00:02";
      }
    ];
  };
}
