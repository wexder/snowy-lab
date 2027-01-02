{
  config,
  lib,
  ...
}:
let
  cfg = config.roles.directWg;
  port = 51824;

  # The office router's own WireGuard stalls for up to ~280 ms, so this tunnel
  # ends on polar-bear itself. The router only forwards UDP 51824
  # to 192.168.240.19.
  ends = {
    polar-fox = {
      ip = "192.168.253.1";
      publicKey = "2rOM77qcINhiA9lmcyCER6xvS4OqB01JBoAfJpCJWTQ=";
      secret = ../../secrets/polar_fox_direct_wg_pk.age;
    };
    polar-bear = {
      ip = "192.168.253.2";
      publicKey = "exBN6ueOkFYzVacotXbg5GJlrwcTdUjuQ3/T/PqlMlo=";
      secret = ../../secrets/polar_bear_direct_wg_pk.age;
    };
  };
  isServer = cfg.end == "polar-bear";
  self = ends.${cfg.end};
  peer = if isServer then ends.polar-fox else ends.polar-bear;
in
{
  options.roles.directWg = {
    enable = lib.mkEnableOption "Enable the direct polar-fox to polar-bear wireguard tunnel";
    end = lib.mkOption {
      type = lib.types.enum (builtins.attrNames ends);
      default = config.networking.hostName;
      description = "Which end of the tunnel this host is";
    };
  };

  config = lib.mkIf cfg.enable {
    age.secrets.directWgPk.file = self.secret;

    networking.firewall.allowedUDPPorts = lib.mkIf isServer [ port ];

    networking.wg-quick.interfaces.directWg0 = {
      address = [ "${self.ip}/30" ];
      privateKeyFile = config.age.secrets.directWgPk.path;
      listenPort = lib.mkIf isServer port;
      peers = [
        (
          {
            publicKey = peer.publicKey;
            allowedIPs = [ "${peer.ip}/32" ];
          }
          // lib.optionalAttrs (!isServer) {
            endpoint = "46.254.69.178:${toString port}";
            persistentKeepalive = 25;
          }
        )
      ];
    };
  };
}
