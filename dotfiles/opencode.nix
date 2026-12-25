{
  config,
  inputs,
  lib,
  pkgs,
  unstable,
  ...
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  upstream = inputs.opencode.packages.${system};
  opencodeSrc = inputs.opencode.outPath;
  # Upstream's nix/hashes.json can lag its Cargo.lock (v2.6.7 pins an older rune rev).
  desktopHashes =
    let
      base = (builtins.fromJSON (builtins.readFile "${opencodeSrc}/nix/hashes.json")).desktop;
    in
    base
    // {
      cargoGit = base.cargoGit // {
        "https://github.com/anomalyco/rune#cf16c6a1109477a8efe848cc8884134ba3d01334" =
          "sha256-u1mDfwn7GY+5Y6fd5sExWX/+9x9VWvkZ5svAP5J2kqI=";
      };
    };
  desktop = unstable.callPackage "${opencodeSrc}/nix/desktop.nix" {
    opencode = upstream.opencode;
    rev = inputs.opencode.rev or "adc701182843aa571988547015c31c3117d3b82f";
    desktopHashes = desktopHashes;
  };
  toolPackages = [
    pkgs.python3
    pkgs.jq
    pkgs.poppler-utils
  ];
  # Home Manager's `tui` option writes tui.json, which OpenCode 2 no longer reads.
  cliSettings = (pkgs.formats.json { }).generate "cli.json" {
    "$schema" = "https://opencode.ai/v2/cli.json";
    session = {
      image_preview = true;
      sidebar = "hide";
    };
    tabs.mode = "off";
  };
in
{
  programs.opencode = {
    enable = true;
    package = pkgs.symlinkJoin {
      name = "opencode";
      paths = [ upstream.opencode ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/opencode \
          --set OPENCODE_DISABLE_CLAUDE_CODE 1 \
          --set CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC 1 \
          --set OPENCODE_DISABLE_FREE_MODELS 1
      '';
      inherit (upstream.opencode) meta version;
    };
    extraPackages = toolPackages;
    settings = {
      shell = "${pkgs.bash}/bin/bash";
      share = "disabled";
      default_agent = "assistant";
      model = "claude-agent/opus";
      plugins = [
        "-opencode.browser"
        "-opencode.provider.claude-context-caps"
        "-opencode.provider.openai-context-caps"
      ];
      compaction = {
        auto = false;
        background = false;
      };
    };
    context = ''
      Don't write code comments unless absolutely necessary. If a reader could work it out from the code, however long that takes, leave the comment out.
    '';
    # Claude Code's base prompt stays underneath with the Claude Agent provider;
    # this counters its coding-only framing.
    agents.assistant = ''
      ---
      description: General-purpose assistant for any topic
      mode: primary
      ---

      In this session you act as a general-purpose assistant, not only a coding tool. Requests can be on any subject: learning, research, writing, analysis, everyday questions, or software.

      Do not treat a request as a software engineering task, or relate it to the current working directory, unless it is clearly about code or files there. Guidance about writing code applies only when you are working on code.

      Only share URLs that the user gave you, that came from a page you fetched, or that you are confident exist. This applies to every subject, not just programming.

      Answer directly and match the depth to the question.

      When the current project has instructions, follow them. They define how to work in that project.
    '';
    commands.ask = ''
      ---
      description: Ask without taking action
      ---

      <question>
      $ARGUMENTS
      </question>

      Answer the question above without taking action. Look into it as much as you need, but don't change, create, or send anything. If an action would help, describe it.
    '';
  };

  home.packages = [
    (pkgs.symlinkJoin {
      name = "opencode-desktop";
      paths = [ desktop ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/opencode-desktop \
          --set OPENCODE_DISABLE_CLAUDE_CODE 1 \
          --set CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC 1 \
          --set OPENCODE_DISABLE_FREE_MODELS 1 \
          --prefix PATH : ${lib.makeBinPath toolPackages}
      '';
      inherit (desktop) meta version;
    })
  ];

  xdg.configFile."opencode/plugins/claude-websearch.ts".source = ./opencode-claude-websearch.ts;

  # OpenCode writes to cli.json from its settings dialog, which fails on a store link.
  home.activation.opencodeCliSettings =
    let
      target = "${config.xdg.configHome}/opencode/cli.json";
    in
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      run install -Dm644 ${cliSettings} "${target}.new"
      run mv -fT "${target}.new" "${target}"
    '';
}
