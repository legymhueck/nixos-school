{
  description = "NixOS configuration for the school mini-PC fleet (pc01-pc16)";

  inputs = {
    # Stable channel the desktop and system packages come from.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Pinned separately so packages that track latest stay reproducible
    # instead of following the nixos-unstable channel.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    { nixpkgs, nixpkgs-unstable, ... }:
    let
      lib = nixpkgs.lib;
      system = "x86_64-linux";

      # The machine list is derived from hardware/ rather than hardcoded, so
      # adding a machine means adding hardware/pcNN.nix and nothing else.
      #
      # Only names matching pcNN are treated as machines, which keeps
      # hardware/TEMPLATE.nix and any notes out of the configuration set.
      #
      # Note: --flake reads the git tree, so a hardware file that is not
      # committed is invisible here and its machine silently disappears.
      machineNames = map
        (n: lib.removeSuffix ".nix" n)
        (builtins.filter
          (n: lib.match "^pc[0-9]{2}\\.nix$" n != null)
          (builtins.attrNames (builtins.readDir ./hardware)));
    in
    {
      nixosConfigurations = lib.genAttrs machineNames (name:
        lib.nixosSystem {
          inherit system;
          specialArgs = { inherit nixpkgs-unstable; };
          modules = [
            ./modules/common.nix
            ./hardware/${name}.nix
            {
              # The label is the hostname, so `hostname` always tells you
              # which machine you are sitting at.
              networking.hostName = name;
            }
          ];
        });
    };
}
