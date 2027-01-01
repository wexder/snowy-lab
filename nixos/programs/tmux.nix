{
  config,
  lib,
  pkgs,
  ...
}:
let
  assistant-resurrect = pkgs.tmuxPlugins.mkTmuxPlugin {
    pluginName = "assistant-resurrect";
    version = "unstable";
    rtpFilePath = "tmux-assistant-resurrect.tmux";
    src = pkgs.fetchFromGitHub {
      owner = "timvw";
      repo = "tmux-assistant-resurrect";
      rev = "1c3309981370fefe77fb3a0708bb2c7f140cd7bf";
      hash = "sha256-CJQzrgGs+YZMLkKWx59Z/1M02VGWEwo34aVhYtbJ8w8=";
    };
  };
in
{
  programs.tmux = {
    enable = true;

    extraConfig = ''
      set -g mode-keys vi
      set -g default-terminal "tmux-256color"

      # Ghostty
      set -as terminal-features ',xterm-ghostty:RGB:extkeys'

      # Kitty graphics passthrough
      set -g allow-passthrough all

      # Required/recommended by image.nvim
      set -g visual-activity off
      set -g focus-events on

      # Keyboard
      set -s extended-keys on

      # Clipboard
      set -g set-clipboard on
    '';

    plugins = with pkgs.tmuxPlugins; [
      {
        plugin = resurrect;
        extraConfig = ''
          set -g @resurrect-capture-pane-contents 'on'
        '';
      }

      assistant-resurrect

      {
        plugin = continuum;
        extraConfig = ''
          set -g @continuum-restore 'on'
          set -g @continuum-save-interval '5'
        '';
      }
    ];
  };
}
