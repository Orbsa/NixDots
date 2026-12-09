# Darwin host: Mojo Work Laptop (MacBook)
{ pkgs, inputs, ... }:

{
  imports = [
    ../shared/packages.nix
    ../modules/tailscale-darwin.nix
    ../darwin
  ];

  nix.settings = {
    extra-trusted-users = [ "ericbell" ];
    extra-experimental-features = "configurable-impure-env";
  };
  system.primaryUser = "ericbell";

  # DisplayLink makes the macOS auth dialog drop Touch ID (password/passkey only)
  system.defaults.CustomSystemPreferences."com.apple.security.authorization".ignoreArd = true;

  # Darwin-specific packages (dev SDKs, LSPs, etc.)
  environment.systemPackages = with pkgs; [
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.omp
    claude-code
    nodejs
    vscode-langservers-extracted
    vscode-extensions.vadimcn.vscode-lldb
  ];
}
