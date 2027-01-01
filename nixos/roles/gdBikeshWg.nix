{
  config,
  lib,
  ...
}:
let
  cfg = config.roles.gdBikeshWg;
in
{
  options.roles.gdBikeshWg = {
    enable = lib.mkEnableOption "Enable bikesh wireguard";
  };

  config = lib.mkIf cfg.enable {
    networking.wg-quick.interfaces = {
      bikeshWg0 = {
        address = [
          "192.168.30.23/32"
        ];
        listenPort = 51820;
        peers = [
          {
            allowedIPs = [
              "192.168.235.5/32"
              "192.168.31.63/32"
              "192.168.31.79/32"
            ];
            endpoint = "176.62.236.187:443";
            publicKey = "NWOMpPm/vXDGKx5pCqHsjvgI6awsL/pYwxTs54H7D04=";
          }
        ];
        privateKeyFile = config.age.secrets.gdBikeshWg.path;
      };
    };
  };
}
