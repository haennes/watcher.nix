{
  description = "NixOS module that watches directories and runs commands on file events";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  };

  outputs =
    {
      nixpkgs,
      self,
      ...
    }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [ "x86_64-linux" ];
      pkgsForSystem = system: (import nixpkgs { inherit system; });
      runTest =
        system: name:
        let
          pkgs = pkgsForSystem system;
        in
        pkgs.testers.runNixOSTest (import ./tests/${name}.nix {
          inherit pkgs;
          module = self.nixosModules.watcher;
        });
    in
    {
      nixosModules = rec {
        watcher = import ./module.nix;
        default = watcher;
      };
      nixosConfigurations.pcA = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./example/example.nix
          self.nixosModules.watcher
        ];
      };
      checks = forAllSystems (
        system:
        let
          test = name: runTest system name;
        in
        {
          fs-watcher-basic = test "basic";
          fs-watcher-recursive = test "recursive";
          fs-watcher-regex = test "regex";
          fs-watcher-user = test "user";
          fs-watcher-env = test "env";
          fs-watcher-if-output-older = test "ifOutputOlder";
        }
      );
      formatter = forAllSystems (
        system:
        let
          pkgs = (pkgsForSystem system);
        in
        pkgs.nixfmt-rfc-style
      );
    };
}
