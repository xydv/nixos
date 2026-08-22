{ inputs, ... }:

{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "aditya";
    extraSpecialArgs = { inherit inputs; };
    sharedModules = [
      inputs.helium.homeModules.default
    ];
    users = {
      aditya = import ./aditya.nix;
    };
  };
}
