{ config, lib, pkgs, inputs, sources, ... }:

let
  kaomojiSource = inputs.fontvibe-kaomoji;
  python = pkgs.python3.withPackages (ps: [ ps.pypinyin ]);
  kaomoji = pkgs.runCommand "kaomoji.mb" { } ''
    ${python}/bin/python ${./convert-kaomoji.py} \
      ${kaomojiSource}/data/core.json > $out
  '';
  wanxiangGram = pkgs.fetchurl {
    inherit (sources.wanxiang-gram) url hash;
  };
  moegirlDict = pkgs.fetchurl {
    inherit (sources.moegirl-dict) url hash;
  };
  # HACK: Skip sync on save; librime's UserDbMerger refreshes stale scores, breaking decay.
  fcitx5Rime = (pkgs.fcitx5-rime.override {
    rimeDataPkgs = [ pkgs.rime-ice ];
  }).overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/rimeengine.cpp \
        --replace-fail 'void RimeEngine::save() { sync(/*userTriggered=*/false); }' \
                       'void RimeEngine::save() {}'
    '';
  });
  rimeYamlTriggers = [
    "${config.xdg.dataFile."fcitx5/rime/default.custom.yaml".source}"
    "${config.xdg.dataFile."fcitx5/rime/rime_ice.custom.yaml".source}"
  ];
  rimeYamlStamp = pkgs.writeText "rime-yaml-inputs" (
    lib.concatStringsSep "\n" ([ "${pkgs.rime-ice}" ] ++ rimeYamlTriggers)
  );
in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5 = {
      waylandFrontend = true;

      addons = with pkgs; [
        fcitx5Rime
        fcitx5-rose-pine
      ];

      quickPhraseFiles.kaomoji = kaomoji;

      settings = {
        inputMethod = {
          GroupOrder."0" = "Group 1";

          "Groups/0" = {
            Name = "Group 1";
            "Default Layout" = "us";
            DefaultIM = "rime";
          };

          "Groups/0/Items/0".Name = "keyboard-us";
          "Groups/0/Items/1".Name = "rime";
        };

        globalOptions = {
          "Hotkey/PrevCandidate"."0" = "Left";
          "Hotkey/NextCandidate"."0" = "Right";
          "Hotkey/PrevPage" = {
            "0" = "minus";
            "1" = "Shift+Tab";
            "2" = "Up";
            "3" = "KP_Up";
            "4" = "Page_Up";
          };
          "Hotkey/NextPage" = {
            "0" = "equal";
            "1" = "Tab";
            "2" = "Down";
            "3" = "KP_Down";
            "4" = "Page_Down";
          };
        };

        addons = {
          classicui.globalSection = {
            Font = "\"LXGW Bright GB 12\"";
            MenuFont = "\"LXGW Bright GB 12\"";
            TrayFont = "\"LXGW Bright GB Medium 12\"";
            Theme = "rose-pine-moon";
          };

          quickphrase.sections.TriggerKey."0" = "Control+semicolon";
        };
      };
    };
  };

  # HACK: Mask XDG autostart to avoid racing with fcitx5-daemon.service.
  xdg.configFile."autostart/org.fcitx.Fcitx5.desktop".text = ''
    [Desktop Entry]
    Hidden=true
  '';

  xdg.dataFile = {
    # Keep outside rimeDataPkgs to avoid copying the model into fcitx5-rime.
    "fcitx5/rime/wanxiang-lts-zh-hans.gram".source = wanxiangGram;
    "fcitx5/rime/moegirl.dict.yaml".source = moegirlDict;

    # librime ignores nested import_tables; omit rime_ice to skip its A-Z/0-9 entries.
    "fcitx5/rime/rime_ice.extended.dict.yaml".text = ''
      ---
      name: rime_ice.extended
      version: "1.0"
      import_tables:
        - cn_dicts/8105
        - cn_dicts/base
        - cn_dicts/ext
        - cn_dicts/tencent
        - cn_dicts/others
        - moegirl
      ...
    '';

    # Avoid hiding classicui when no candidates match.
    "fcitx5/rime/lua/raw_fallback.lua".text = ''
      local function raw_fallback(input, env)
        local empty = true
        for cand in input:iter() do
          empty = false
          yield(cand)
        end
        if not empty then
          return
        end

        local ctx = env.engine.context
        local seg = ctx.composition:back()
        if not seg then
          return
        end

        local text = ctx.input:sub(seg.start + 1, seg._end)
        if #text > 0 then
          yield(Candidate("raw", seg.start, seg._end, text, ""))
        end
      end

      return raw_fallback
    '';

    "fcitx5/rime/default.custom.yaml".text = ''
      patch:
        __include: rime_ice_suggestion:/
        schema_list:
          - schema: rime_ice
        # Avoid conflicting with fcitx5 AltTriggerKeys.
        ascii_composer/switch_key/Shift_L: noop
        # fcitx5-rime forwards raw XKB keys.
        key_binder/+:
          bindings/+:
            - { when: has_menu, accept: Shift+ISO_Left_Tab, send: Page_Up }
            - { when: has_menu, accept: Tab, send: Page_Down }
    '';

    "fcitx5/rime/rime_ice.custom.yaml".text = ''
      patch:
        translator/dictionary: rime_ice.extended
        grammar:
          language: wanxiang-lts-zh-hans
          collocation_max_length: 6
          collocation_min_length: 2
          collocation_penalty: -14
          non_collocation_penalty: -6
          weak_collocation_penalty: -100
        translator/max_homophones: 8
        translator/core_word_length: 4
        translator/max_word_length: 7
        translator/contextual_suggestions: true
        # Omitting states sets defaults without duplicating menu entries.
        switches/+:
          - name: ascii_punct
            reset: 1
          - name: _linear
            reset: 1
        speller/algebra/+:
          - derive/eng$/en/
          - derive/en$/eng/
          - derive/ing$/in/
          - derive/in$/ing/
        "engine/filters/@after last": "lua_filter@*raw_fallback"
    '';
  };

  # HACK: librime only checks source mtimes, which stay 1970-01-01 in /nix/store.
  home.activation.clearRimeYamlCache =
    lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "linkGeneration" ] ''
      rimeDir="${config.xdg.dataHome}/fcitx5/rime"
      if [[ -d "$rimeDir/build" && ! "$rimeDir/build/.nix-yaml-inputs" -ef ${rimeYamlStamp} ]]; then
        run rm -f "$rimeDir/build"/*.yaml
        run touch "$rimeDir"
        run ln -sfn ${rimeYamlStamp} "$rimeDir/build/.nix-yaml-inputs"
      fi
    '';

  systemd.user.services.fcitx5-daemon.Unit.X-Restart-Triggers = rimeYamlTriggers;

  home.sessionVariables = {
    QT_IM_MODULE  = "fcitx";
    QT_IM_MODULES = "wayland;fcitx";
  };
}
