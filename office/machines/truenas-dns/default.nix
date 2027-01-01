{
  nixpkgs,
  disko,
  agenix,
  deploy-rs,
}@attrs:

let
  makeOs =
    ip:
    nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = attrs // {
        inherit ip;
      };
      modules = [
        ./configuration.nix
        agenix.nixosModules.default
        disko.nixosModules.disko
      ];
    };

  makeNode = ip: {
    sshUser = "root";
    hostname = ip;
    sshOpts = [
      "-i"
      "~/.ssh/AI"
    ];
    profiles.system = {
      user = "root";
      path = deploy-rs.lib.x86_64-linux.activate.nixos (makeOs ip);
    };
  };
in
{
  deploy = {
    xenDns3 = makeNode "192.168.240.206";
  };
  nixosConfigurations = {
    xenDns3 = makeOs "192.168.240.206";
  };
}
