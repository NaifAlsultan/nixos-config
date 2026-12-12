{
  config,
  lib,
  pkgs,
  unstable,
  ...
}:

let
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
      paths = [ unstable.opencode ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/opencode \
          --set OPENCODE_DISABLE_CLAUDE_CODE 1 \
          --set CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC 1
      '';
      inherit (unstable.opencode) meta version;
    };
    extraPackages = [
      pkgs.python3
      pkgs.jq
      pkgs.poppler-utils
    ];
    settings = {
      shell = "${pkgs.bash}/bin/bash";
      share = "disabled";
      default_agent = "assistant";
      model = "claude-agent/opus";
    };
    context = ''
      Everything in this file takes precedence over any other instructions in my context, except my direct messages.

      You can think between tool calls, but don't speak. Never announce launched subagents. Speak only when the work is done or you need me.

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
    commands.swarm = ''
      ---
      description: Do a task with DeepSeek subagents
      ---

      <task>
      $ARGUMENTS
      </task>

      Do the task above through subagents: the `general` agent with model `opencode-go/deepseek-v4.1-flash#high` or `opencode-go/deepseek-v4.1-flash#max`, whichever each part needs. Split it into as many as the task deserves, and review their work before you accept it. If it needs the web, tell them to use the browser when webfetch fails.

      This applies only to this task. Once it's done, go back to working as you normally would.
    '';
  };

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
