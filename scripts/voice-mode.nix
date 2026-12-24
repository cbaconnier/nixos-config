{ pkgs }:

# Switch voice effect
#
#   voice-mode default         hardware mic + its default EasyEffects preset
#   voice-mode banshee         banshee virtual mic + empty EasyEffects preset
#   voice-mode dragon          dragon virtual mic + empty EasyEffects preset
#   voice-mode double-entity   double-entity virtual mic + empty EasyEffects preset
#   voice-mode storyteller     storyteller virtual mic + empty EasyEffects preset
#   voice-mode ghost           ghost virtual mic + empty EasyEffects preset
#   voice-mode walkie-talkie   walkie-talkie virtual mic + empty EasyEffects preset
#   voice-mode robot           robot virtual mic + empty EasyEffects preset
#   voice-mode imp             imp virtual mic + empty EasyEffects preset
#   voice-mode oracle          oracle virtual mic + empty EasyEffects preset
#   voice-mode ogre            ogre virtual mic + empty EasyEffects preset
#   voice-mode pumpking        pumpking virtual mic + empty EasyEffects preset
#   voice-mode mind-flayer     mind-flayer virtual mic + empty EasyEffects preset
#   voice-mode plain           plain virtual mic (natural voice) + empty EasyEffects preset
#
#   voice-mode ogre cave       same, heard in an environment: normal, cave, well, church,
#                              pit, door or far
#   voice-mode plain choir     same, spoken by a group: solo or choir
#   voice-mode plain church choir
#
#   voice-mode status          the voice, environment, group and hardware mic in use
#
# Environment and group are remembered: a voice starts with the last ones chosen.
# `default` is never in an environment; `plain` is the natural voice that can be.
#
# EasyEffects stays between the source and everything else; a mode only changes the
# system default source and the EasyEffects input preset. Virtual voices are the systemd
# user services of modules/nixos/virtual-voices.
pkgs.writeShellScriptBin "voice-mode" ''
  set -euo pipefail

  # Name of the hardware mic in use to keep as default.
  state="$XDG_RUNTIME_DIR/voice-mic"

  # Print the hardware mic node name.
  # The current default source if it is an ALSA input, otherwise the one remembered in $state.
  hardware_mic() {
    local cur
    cur=$(${pkgs.wireplumber}/bin/wpctl inspect @DEFAULT_AUDIO_SOURCE@ \
      | sed -n 's/.*node\.name = "\(.*\)".*/\1/p' | head -1)
    case "$cur" in
      alsa_input.*) echo "$cur" > "$state" ;;
      *) [ -f "$state" ] || { echo "no hardware mic selected" >&2; exit 1; } ;;
    esac
    cat "$state"
  }

  # Print the EasyEffects preset for the hardware mic $1, no effects for an unknown mic.
  default_preset() {
    case "$1" in
      alsa_input.usb-Audio_Technica_Corp_ATR2100x-USB_Microphone-*) echo atr2100x-default ;;
      alsa_input.usb-C-Media_Electronics_Inc._USB_Advanced_Audio_Device-*) echo rode-default ;;
      *) echo blank_input ;;
    esac
  }

  # Make source $1 the system default and load EasyEffects input preset $2. 
  use() {
    ${pkgs.pipewire}/bin/pw-metadata -n default 0 default.configured.audio.source \
      "{\"name\":\"$1\"}" Spa:String:JSON > /dev/null
    easyeffects -l "$2"
  }

  # Virtual voice services, see modules/nixos/virtual-voices.
  voices="banshee dragon double-entity storyteller ghost walkie-talkie robot imp oracle ogre pumpking plain mind-flayer"

  # Stop every virtual voice service except $1.
  stop_voices_except() {
    for v in $voices; do [ "$v" = "$1" ] || systemctl --user stop "$v"; done
  }

  # Environments and groups, see modules/nixos/virtual-voices.
  envs="normal cave well church pit door far"
  envstate="$XDG_RUNTIME_DIR/voice-env"
  oldenv=$(cat "$envstate" 2>/dev/null || echo normal)
  groups="solo choir"
  groupstate="$XDG_RUNTIME_DIR/voice-group"
  oldgroup=$(cat "$groupstate" 2>/dev/null || echo solo)

  usage() {
    echo "usage: voice-mode {default|''${voices// /|}} [''${envs// /|}] [''${groups// /|}]" >&2
    echo "       voice-mode status" >&2
    exit 1
  }
  mode="''${1:-}"

  if [ "$mode" = status ]; then
    voice=default
    for v in $voices; do
      if systemctl --user is-active --quiet "$v"; then voice=$v; fi
    done
    # `default` has no environment or group, whatever is remembered.
    [ "$voice" != default ] || { oldenv=none; oldgroup=none; }
    echo "voice:$voice env:$oldenv group:$oldgroup mic:$(cat "$state" 2>/dev/null || echo unknown)"
    exit 0
  fi

  case " default $voices " in *" $mode "*) ;; *) usage ;; esac
  shift
  env=$oldenv
  group=$oldgroup
  for arg in "$@"; do
    case " $envs " in *" $arg "*) env=$arg; continue ;; esac
    case " $groups " in *" $arg "*) group=$arg; continue ;; esac
    usage
  done
  echo "$env" > "$envstate"
  echo "$group" > "$groupstate"

  # Also records the hardware mic, which the voice services read at startup.
  mic=$(hardware_mic)

  case "$mode" in
    default)
      use "$mic" "$(default_preset "$mic")"
      stop_voices_except ""
      ;;
    *)
      stop_voices_except "$mode"
      # A running voice only picks up a new environment or group when restarted.
      if [ "$env" = "$oldenv" ] && [ "$group" = "$oldgroup" ]; then
        systemctl --user start "$mode"
      else
        systemctl --user restart "$mode"
      fi
      use "''${mode}_source" blank_input
      ;;
  esac
''
