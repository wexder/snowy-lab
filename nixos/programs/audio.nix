{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Chromium's sandbox kills tidal-hifi's renderer on startup, leaving an empty
  # window. The app's own "disable sandbox" setting is applied after the zygote
  # has already been sandboxed, which crashes it the same way, so the flag has
  # to be on the command line.
  tidal-hifi = pkgs.symlinkJoin {
    name = "tidal-hifi-no-sandbox";
    paths = [ pkgs.tidal-hifi ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/tidal-hifi --add-flags --no-sandbox
    '';
  };
in
{
  home.packages = [
    tidal-hifi
    pkgs.playerctl
  ];

  services.mpris-proxy.enable = true;
  # services.mpd-mpris.enable = true;
}
