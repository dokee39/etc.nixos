{ pkgs, osConfig, inputs, customPackages, ... }:

let
  pichat = pkgs.writeShellScriptBin "pichat" ''
    args=(); here=
    for a; do [ "$a" = "--here" ] && here=1 || args+=("$a"); done
    [ "$here" ] || cd /tmp
    pi --append-system-prompt ${./APPEND_SYSTEM.md} \
       --append-system-prompt ${./chat-instruction.md} \
       "''${args[@]}"
  '';

  web-tool = pkgs.symlinkJoin {
    inherit (customPackages.web-tool) pname version;
    name = "${customPackages.web-tool.pname}-${customPackages.web-tool.version}";
    paths = [ customPackages.web-tool ];
    preferLocalBuild = true;
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/web-tool \
        --set-default BRAVE_API_KEY_FILE ${osConfig.age.secrets.brave-api-key.path}
    '';
  };
in
{
  programs.pi-coding-agent = {
    enable = true;
    package = pkgs.symlinkJoin {
      inherit (pkgs.pi-coding-agent) meta pname version;
      name = "${pkgs.pi-coding-agent.pname}-${pkgs.pi-coding-agent.version}";
      paths = [ pkgs.pi-coding-agent ];
      preferLocalBuild = true;
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/pi \
        --run 'export CLIPROXYAPI_API_KEY="$(<${osConfig.age.secrets.cliproxyapi-api-key.path})"'
      '';
    };

    extraPackages = [ pkgs.nodejs ];

    settings = {
      quietStartup = true;
      collapseChangelog = true;

      enableInstallTelemetry = false;
      enableAnalytics = false;

      defaultProvider = "cliproxyapi";
      defaultModel = "flash";
      defaultThinkingLevel = "high";

      autocompleteMaxVisible = 10;

      packages = [
        "npm:@firstpick/pi-themes-bundle"
        "npm:@aliou/pi-guardrails"
        "npm:@sherif-fanous/pi-rtk"
        "npm:pi-dynamic-context-pruning"
        "npm:@router-for-me/pi-cliproxyapi-provider"
      ];

      theme = "rose-pine";
    };
  };

  home.packages = [ pkgs.rtk pichat web-tool ];

  home.file.".pi/agent/APPEND_SYSTEM.md".source = ./APPEND_SYSTEM.md;
  home.file.".pi/agent/prompts" = {
    source = ./prompts;
    recursive = true;
  };

  home.file.".pi/agent/skills" = {
    source = ./skills;
    recursive = true;
  };
  home.file.".pi/agent/skills/readable-writing/SKILL.md".text = ''
    ---
    name: readable-writing
    description: 自然语言写作规则。
    disable-model-invocation: true
    ---

  '' + builtins.readFile "${inputs.readable-ai-writing}/自然语言写作规则.md";

  home.file.".pi/agent/extensions/system-prompt.ts".source = ./extensions/system-prompt.ts;
  home.file.".pi/agent/extensions/web-tools.ts".source = ./extensions/web-tools.ts;
  home.file.".pi/agent/extensions/notify.ts".source = ./extensions/notify.ts;
}
