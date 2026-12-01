{ pkgs, inputs, ... }:

{
  _module.args.unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };

  imports = [
    ../dotfiles/claude-code.nix
    ../dotfiles/direnv.nix
    ../dotfiles/gh.nix
    ../dotfiles/ghostty.nix
    ../dotfiles/git.nix
    ../dotfiles/helix.nix
    ../dotfiles/nushell.nix
    ../dotfiles/opencode.nix
    ../dotfiles/starship.nix
  ];

  home.sessionVariables.NIXPKGS_ALLOW_UNFREE = "1";

  home.packages = with pkgs; [
    btop
    obsidian
    typst
    unzip
    nerd-fonts.symbols-only
    noto-fonts
  ];
}
