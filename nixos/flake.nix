{
  description = "NixOS configuration with Niri + iNiR, Qylock quickshell lockscreen (7 favorite themes), greetd, and Plymouth";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/6510408d147d8c5e6d76043e899e9251756f6a75";

    inir-nixos = {
      url = "github:LATAR-web/inir-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    qylock = {
      url = "github:Darkkal44/qylock";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    silentsddm = {
      url = "github:uiriansan/SilentSDDM";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    chaotic = {
      url = "github:chaotic-cx/nyx";
    };
  };

  outputs = { self, nixpkgs, inir-nixos, qylock, silentsddm, chaotic, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit qylock silentsddm; };
      modules = [
        ./hardware-configuration.nix
        ./configuration.nix
        inir-nixos.nixosModules.default
        chaotic.nixosModules.default
      ];
    };
  };
}
