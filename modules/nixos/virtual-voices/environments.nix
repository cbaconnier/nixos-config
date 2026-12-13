{
  ladspa,
  lv2,
  builtin,
  link,
  lsp,
  ...
}:

# Places a voice is heard in. An environment is a graph appended after the voice graph;
# its node names start with `env_` so they never collide with the nodes of a voice.
# `normal` adds nothing.
let
  delay =
    name: seconds:
    (builtin name "delay" { "Delay (s)" = seconds; })
    // {
      config."max-delay" = 1.0;
    };

  limiter = lv2 "env_limiter" "${lsp}limiter_mono" {
    g_in = 1.0;
    boost = 0.0;
    alr = 0.0;
    th = 0.708;
  };
in
{
  normal = null;

  # Cave: a long dark tail, no distinct echo.
  cave = {
    nodes = [
      (builtin "env_in" "copy" { })
      # Wet only; the dry signal is mixed back in by `env_mix`.
      (ladspa "env_verb" "gverb_1216" "gverb" {
        "Roomsize (m)" = 60.0;
        "Reverb time (s)" = 3.0;
        Damping = 0.5;
        "Input bandwidth" = 0.6;
        "Dry signal level (dB)" = -70.0;
        "Early reflection level (dB)" = -12.0;
        "Tail level (dB)" = -10.0;
      })
      (builtin "env_verb_hp" "bq_highpass" {
        Freq = 150.0;
        Q = 0.707;
      })
      (builtin "env_verb_lp" "bq_lowpass" {
        Freq = 4000.0;
        Q = 0.707;
      })
      # Linear gains: voice 1.0, reverb 0.3.
      (builtin "env_mix" "mixer" {
        "Gain 1" = 1.0;
        "Gain 2" = 0.3;
      })
      limiter
    ];
    links = [
      (link "env_in:Out" "env_verb:Input")
      (link "env_verb:Left output" "env_verb_hp:In")
      (link "env_verb_hp:Out" "env_verb_lp:In")
      (link "env_in:Out" "env_mix:In 1")
      (link "env_verb_lp:Out" "env_mix:In 2")
      (link "env_mix:Out" "env_limiter:in")
    ];
    inputs = [ "env_in:In" ];
    outputs = [ "env_limiter:out" ];
  };

  # Bottom of a well: a ringing stone shaft, a honky tube.
  well = {
    nodes = [
      (builtin "env_in" "copy" { })
      # Wet only; the dry signal is mixed back in by `env_mix`.
      (ladspa "env_verb" "gverb_1216" "gverb" {
        "Roomsize (m)" = 20.0;
        "Reverb time (s)" = 2.0;
        Damping = 0.7;
        "Input bandwidth" = 0.75;
        "Dry signal level (dB)" = -70.0;
        "Early reflection level (dB)" = -8.0;
        "Tail level (dB)" = -10.0;
      })
      (builtin "env_verb_hp" "bq_highpass" {
        Freq = 200.0;
        Q = 0.707;
      })
      # Linear gains: voice 0.7, reverb 0.6.
      (builtin "env_mix" "mixer" {
        "Gain 1" = 0.7;
        "Gain 2" = 0.6;
      })
      (builtin "env_tube" "bq_peaking" {
        Freq = 500.0;
        Q = 1.2;
        Gain = 4.0;
      })
      (builtin "env_top" "bq_lowpass" {
        Freq = 5000.0;
        Q = 0.707;
      })
      limiter
    ];
    links = [
      (link "env_in:Out" "env_verb:Input")
      (link "env_verb:Left output" "env_verb_hp:In")
      (link "env_in:Out" "env_mix:In 1")
      (link "env_verb_hp:Out" "env_mix:In 2")
      (link "env_mix:Out" "env_tube:In")
      (link "env_tube:Out" "env_top:In")
      (link "env_top:Out" "env_limiter:in")
    ];
    inputs = [ "env_in:In" ];
    outputs = [ "env_limiter:out" ];
  };

  # Church: a very long, clear tail that starts a moment after the voice.
  church = {
    nodes = [
      (builtin "env_in" "copy" { })
      (delay "env_predelay" 0.04)
      # Wet only; the dry signal is mixed back in by `env_mix`.
      (ladspa "env_verb" "gverb_1216" "gverb" {
        "Roomsize (m)" = 80.0;
        "Reverb time (s)" = 4.5;
        Damping = 0.3;
        "Input bandwidth" = 0.8;
        "Dry signal level (dB)" = -70.0;
        "Early reflection level (dB)" = -14.0;
        "Tail level (dB)" = -10.0;
      })
      (builtin "env_verb_hp" "bq_highpass" {
        Freq = 200.0;
        Q = 0.707;
      })
      (builtin "env_verb_lp" "bq_lowpass" {
        Freq = 7000.0;
        Q = 0.707;
      })
      # Linear gains: voice 1.0, reverb 0.35.
      (builtin "env_mix" "mixer" {
        "Gain 1" = 1.0;
        "Gain 2" = 0.35;
      })
      limiter
    ];
    links = [
      (link "env_in:Out" "env_predelay:In")
      (link "env_predelay:Out" "env_verb:Input")
      (link "env_verb:Left output" "env_verb_hp:In")
      (link "env_verb_hp:Out" "env_verb_lp:In")
      (link "env_in:Out" "env_mix:In 1")
      (link "env_verb_lp:Out" "env_mix:In 2")
      (link "env_mix:Out" "env_limiter:in")
    ];
    inputs = [ "env_in:In" ];
    outputs = [ "env_limiter:out" ];
  };

  # Pit dug in the earth, heard from above: muffled, boxy, close walls and no tail.
  pit = {
    nodes = [
      (builtin "env_in" "copy" { })
      # Wet only; the dry signal is mixed back in by `env_mix`.
      (ladspa "env_verb" "gverb_1216" "gverb" {
        "Roomsize (m)" = 15.0;
        "Reverb time (s)" = 0.3;
        Damping = 0.9;
        "Input bandwidth" = 0.4;
        "Dry signal level (dB)" = -70.0;
        "Early reflection level (dB)" = -6.0;
        "Tail level (dB)" = -18.0;
      })
      (builtin "env_verb_hp" "bq_highpass" {
        Freq = 250.0;
        Q = 0.707;
      })
      # Linear gains: voice 0.7, reverb 0.3.
      (builtin "env_mix" "mixer" {
        "Gain 1" = 0.7;
        "Gain 2" = 0.3;
      })
      (builtin "env_box" "bq_peaking" {
        Freq = 350.0;
        Q = 1.0;
        Gain = 4.0;
      })
      (builtin "env_top" "bq_lowpass" {
        Freq = 3000.0;
        Q = 0.707;
      })
      limiter
    ];
    links = [
      (link "env_in:Out" "env_verb:Input")
      (link "env_verb:Left output" "env_verb_hp:In")
      (link "env_in:Out" "env_mix:In 1")
      (link "env_verb_hp:Out" "env_mix:In 2")
      (link "env_mix:Out" "env_box:In")
      (link "env_box:Out" "env_top:In")
      (link "env_top:Out" "env_limiter:in")
    ];
    inputs = [ "env_in:In" ];
    outputs = [ "env_limiter:out" ];
  };

  # Behind a door: the voice fills its own room, then only the lows get through.
  door = {
    nodes = [
      (builtin "env_in" "copy" { })
      # Wet only; the dry signal is mixed back in by `env_mix`.
      (ladspa "env_verb" "gverb_1216" "gverb" {
        "Roomsize (m)" = 20.0;
        "Reverb time (s)" = 0.6;
        Damping = 0.7;
        "Input bandwidth" = 0.6;
        "Dry signal level (dB)" = -70.0;
        "Early reflection level (dB)" = -6.0;
        "Tail level (dB)" = -12.0;
      })
      # Linear gains: voice 0.6, room 0.25.
      (builtin "env_mix" "mixer" {
        "Gain 1" = 0.6;
        "Gain 2" = 0.25;
      })
      (builtin "env_lp1" "bq_lowpass" {
        Freq = 800.0;
        Q = 0.707;
      })
      (builtin "env_lp2" "bq_lowpass" {
        Freq = 800.0;
        Q = 0.707;
      })
      (builtin "env_body" "bq_peaking" {
        Freq = 200.0;
        Q = 1.0;
        Gain = 3.0;
      })
      (builtin "env_gain" "linear" { Mult = 0.5; })
      limiter
    ];
    links = [
      (link "env_in:Out" "env_verb:Input")
      (link "env_in:Out" "env_mix:In 1")
      (link "env_verb:Left output" "env_mix:In 2")
      (link "env_mix:Out" "env_lp1:In")
      (link "env_lp1:Out" "env_lp2:In")
      (link "env_lp2:Out" "env_body:In")
      (link "env_body:Out" "env_gain:In")
      (link "env_gain:Out" "env_limiter:in")
    ];
    inputs = [ "env_in:In" ];
    outputs = [ "env_limiter:out" ];
  };

  # Far away outdoors: thin and quiet, more reflections than voice, echoes dying away.
  far = {
    nodes = [
      (builtin "env_hp" "bq_highpass" {
        Freq = 400.0;
        Q = 0.707;
      })
      (builtin "env_lp" "bq_lowpass" {
        Freq = 2500.0;
        Q = 0.707;
      })
      # Wet only; the dry signal is mixed back in by `env_mix`.
      (ladspa "env_verb" "gverb_1216" "gverb" {
        "Roomsize (m)" = 100.0;
        "Reverb time (s)" = 1.8;
        Damping = 0.5;
        "Input bandwidth" = 0.6;
        "Dry signal level (dB)" = -70.0;
        "Early reflection level (dB)" = -10.0;
        "Tail level (dB)" = -12.0;
      })
      (lv2 "env_echo" "urn:zamaudio:ZamDelay" {
        time = 380.0;
        feedb = 0.35;
        lpf = 2500.0;
        drywet = 1.0;
        gain = 0.0;
      })
      # Linear gains: voice 0.3, reflections 0.35, echoes 0.15.
      (builtin "env_mix" "mixer" {
        "Gain 1" = 0.3;
        "Gain 2" = 0.35;
        "Gain 3" = 0.15;
      })
      limiter
    ];
    links = [
      (link "env_hp:Out" "env_lp:In")
      (link "env_lp:Out" "env_verb:Input")
      (link "env_lp:Out" "env_echo:lv2_audio_in_1")
      (link "env_lp:Out" "env_mix:In 1")
      (link "env_verb:Left output" "env_mix:In 2")
      (link "env_echo:lv2_audio_out_1" "env_mix:In 3")
      (link "env_mix:Out" "env_limiter:in")
    ];
    inputs = [ "env_hp:In" ];
    outputs = [ "env_limiter:out" ];
  };
}
