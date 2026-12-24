{ pkgs }:

# Shared building blocks for the virtual voices: every voice is a PipeWire filter-chain
# exposed as a virtual mic (<name>_source), running in its own pipewire process so a
# crashing plugin cannot take the audio server down, and restarted by systemd.
rec {
  # autotalent, patched to run inside PipeWire: its pitch detector sometimes yields a
  # non-finite pitch, which then indexes iNotes[] out of bounds and crashes or hangs the voice.
  # Such a pitch is ignored. -ffast-math must go: it lets the compiler drop that check (and
  # needs libmvec, which the stock build does not link).
  autotalent = pkgs.autotalent.overrideAttrs (o: {
    postPatch = (o.postPatch or "") + ''
      substituteInPlace Makefile --replace-fail " -ffast-math" ""
      substituteInPlace autotalent.c \
        --replace-fail \
          "if (conf>=psAutotalent->vthresh) {" \
          "if (conf>=psAutotalent->vthresh && tf > -1000.0f && tf < 1000.0f) {" \
        --replace-fail \
          "outpitch = (1-fPull)*outpitch + fPull*fFixed;" \
          "outpitch = (1-fPull)*outpitch + fPull*fFixed; if (!(outpitch > -1000.0f && outpitch < 1000.0f)) outpitch = 0;"
    '';
  });

  # LADSPA_PATH / LV2_PATH of the voice processes.
  plugins = pkgs.symlinkJoin {
    name = "virtual-voice-plugins";
    paths = [
      autotalent
      pkgs.ladspaPlugins
      pkgs.lsp-plugins
      pkgs.zam-plugins
      pkgs.mda_lv2
    ];
  };

  lsp = "http://lsp-plug.in/plugins/lv2/";

  # Graph node constructors.
  ladspa = name: plugin: label: control: {
    type = "ladspa";
    inherit
      name
      plugin
      label
      control
      ;
  };
  lv2 = name: plugin: control: {
    type = "lv2";
    inherit name plugin control;
  };
  builtin = name: label: control: {
    type = "builtin";
    inherit name label control;
  };
  link = output: input: { inherit output input; };

  # `voice` followed by `layer`, a group (groups.nix) or an environment (environments.nix);
  # null adds nothing.
  chain =
    voice: layer:
    if layer == null then
      voice
    else
      voice
      // {
        nodes = voice.nodes ++ layer.nodes;
        links =
          voice.links
          ++ [ (link (builtins.head voice.outputs) (builtins.head layer.inputs)) ]
          ++ layer.links;
        inherit (layer) outputs;
      };

  # systemd user service of the voice `name`. `voice` has a `description` and a filter
  # graph (`nodes`, `links`, `inputs`, `outputs`). The mic, group and environment are not
  # part of the service: voice-mode writes the hardware mic name to
  # $XDG_RUNTIME_DIR/voice-mic, the group to voice-group and the environment to voice-env.
  service =
    groups: envs: name: voice:
    let
      # `micgain` is a fixed gain in front of every voice. The Rode NT USB at 25% volume is
      # about 14 dB quieter than the ATR2100x, so it gets a config with a gain of 5; the
      # wrapper below picks the config from the mic and environment voice-mode recorded.
      args = micgain: voice: {
        "node.description" = voice.description;
        "filter.graph" = {
          # fixed gain in front of the voice, see `micgain` above
          nodes = [ (builtin "micgain" "linear" { Mult = micgain; }) ] ++ voice.nodes;
          links = [ (link "micgain:Out" (builtins.head voice.inputs)) ] ++ voice.links;
          inputs = [ "micgain:In" ];
          inherit (voice) outputs;
        };
        # Raw mic in, linked by link-mic. node.autoconnect is off so EasyEffects does not
        # redirect the stream to its own source.
        "capture.props" = {
          "node.name" = "${name}_capture";
          "node.passive" = true;
          "node.autoconnect" = false;
          "audio.rate" = 48000;
          "audio.position" = [ "MONO" ];
        };
        "playback.props" = {
          "node.name" = "${name}_source";
          "node.description" = voice.description;
          "media.class" = "Audio/Source";
          "audio.rate" = 48000;
          "audio.position" = [ "MONO" ];
          # Low priority: never picked as default source unless selected explicitly.
          "priority.session" = 10;
        };
      };

      config =
        micgain: group: env:
        pkgs.writeText "${name}.conf" (
          builtins.toJSON {
            "context.modules" = [
              { name = "libpipewire-module-protocol-native"; }
              { name = "libpipewire-module-client-node"; }
              { name = "libpipewire-module-adapter"; }
              {
                name = "libpipewire-module-filter-chain";
                args = args micgain (chain (chain voice group) env);
              }
            ];
          }
        );

      # <group>-<environment>-<mic>.conf for every group, environment and mic gain.
      configs = pkgs.linkFarm "${name}-configs" (
        pkgs.lib.concatLists (
          pkgs.lib.mapAttrsToList (
            groupName: group:
            pkgs.lib.concatLists (
              pkgs.lib.mapAttrsToList (envName: env: [
                {
                  name = "${groupName}-${envName}-rode.conf";
                  path = config 5.0 group env;
                }
                {
                  name = "${groupName}-${envName}-default.conf";
                  path = config 1.0 group env;
                }
              ]) envs
            )
          ) groups
        )
      );

      run = pkgs.writeShellScript "${name}-run" ''
        case "$(cat "$XDG_RUNTIME_DIR/voice-mic")" in
          alsa_input.usb-C-Media_Electronics_Inc._USB_Advanced_Audio_Device-*) mic=rode ;;
          *) mic=default ;;
        esac
        group=$(cat "$XDG_RUNTIME_DIR/voice-group" 2>/dev/null || echo solo)
        env=$(cat "$XDG_RUNTIME_DIR/voice-env" 2>/dev/null || echo normal)
        exec ${pkgs.pipewire}/bin/pipewire -c "${configs}/$group-$env-$mic.conf"
      '';

      # Wait for the capture port, then link the hardware mic to it.
      link-mic = pkgs.writeShellScript "${name}-link-mic" ''
        plink=${pkgs.pipewire}/bin/pw-link
        mic=$(cat "$XDG_RUNTIME_DIR/voice-mic")
        for _ in $(seq 50); do
          $plink -i | grep -q '^${name}_capture:input_MONO$' && break
          sleep 0.2
        done
        $plink "$($plink -o | grep -m1 "^$mic:capture_")" ${name}_capture:input_MONO
      '';
    in
    {
      description = "${voice.description} voice";
      bindsTo = [ "pipewire.service" ];
      after = [
        "pipewire.service"
        "wireplumber.service"
      ];
      environment = {
        LADSPA_PATH = "${plugins}/lib/ladspa";
        LV2_PATH = "${plugins}/lib/lv2";
      };
      serviceConfig = {
        ExecStart = "${run}";
        ExecStartPost = "${link-mic}";
        Restart = "on-failure";
        RestartSec = 1;
      };
    };
}
