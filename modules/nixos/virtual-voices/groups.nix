{
  ladspa,
  lv2,
  builtin,
  link,
  lsp,
  ...
}:

# Groups a voice is spoken by, placed between the voice and the environment. Node names
# start with `choir_` so they never collide with a voice or an environment. `solo` adds nothing.
let
  # One more person: own pitch (semitones), throat size (`warp`, formants), lateness
  # (seconds, on top of the shifter's latency), slow pitch drift (Hz) and distance (low-pass).
  person =
    name:
    {
      semitones,
      warp,
      late,
      drift,
      top,
    }:
    {
      nodes = [
        (
          (builtin "${name}_late" "delay" { "Delay (s)" = late; })
          // {
            config."max-delay" = 0.2;
          }
        )
        # Same time-domain shifter as dragon: one scale note is one semitone.
        (ladspa "${name}_pitch" "autotalent" "autotalent" {
          "Pitch shift (scale notes)" = semitones;
          "Correction strength" = 0.0;
          "Pull to fixed pitch" = 0.0;
          "Formant correction" = 1.0;
          "Formant warp" = warp;
          "LFO depth" = 0.2;
          "LFO rate (Hz)" = drift;
          Mix = 1.0;
          Bb = 0.0;
          Db = 0.0;
          Eb = 0.0;
          Gb = 0.0;
          Ab = 0.0;
        })
        # Formant correction adds a strong DC offset, which would drive the limiter.
        (builtin "${name}_low" "bq_highpass" {
          Freq = 100.0;
          Q = 0.707;
        })
        (builtin "${name}_top" "bq_lowpass" {
          Freq = top;
          Q = 0.707;
        })
      ];
      links = [
        (link "choir_in:Out" "${name}_late:In")
        (link "${name}_late:Out" "${name}_pitch:Input")
        (link "${name}_pitch:Output" "${name}_low:In")
        (link "${name}_low:Out" "${name}_top:In")
      ];
    };

  # Delays are uneven: evenly spaced copies ring metallic.
  people = [
    (person "choir_1" {
      semitones = -2.0;
      warp = -0.15;
      late = 0.0;
      drift = 0.31;
      top = 7000.0;
    })
    (person "choir_2" {
      semitones = 1.6;
      warp = 0.15;
      late = 0.027;
      drift = 0.43;
      top = 6000.0;
    })
    (person "choir_3" {
      semitones = -3.0;
      warp = -0.15;
      late = 0.049;
      drift = 0.23;
      top = 5500.0;
    })
    (person "choir_4" {
      semitones = 2.8;
      warp = 0.15;
      late = 0.078;
      drift = 0.37;
      top = 5000.0;
    })
    (person "choir_5" {
      semitones = -0.8;
      warp = 0.08;
      late = 0.117;
      drift = 0.19;
      top = 4500.0;
    })
  ];
in
{
  solo = null;

  # Choir: you and five people speaking in unison.
  choir = {
    nodes = [
      (builtin "choir_in" "copy" { })
    ]
    ++ builtins.concatMap (p: p.nodes) people
    ++ [
      # Linear gains: you, then the five people. Formant correction makes the lowered ones
      # (1, 3 and 5) about 4 dB louder, hence their smaller gains.
      (builtin "choir_mix" "mixer" {
        "Gain 1" = 0.8;
        "Gain 2" = 0.42;
        "Gain 3" = 0.6;
        "Gain 4" = 0.33;
        "Gain 5" = 0.5;
        "Gain 6" = 0.38;
      })
      (lv2 "choir_limiter" "${lsp}limiter_mono" {
        g_in = 0.8;
        boost = 0.0;
        alr = 0.0;
        th = 0.708;
      })
    ];
    links =
      builtins.concatMap (p: p.links) people
      ++ [
        (link "choir_in:Out" "choir_mix:In 1")
        (link "choir_1_top:Out" "choir_mix:In 2")
        (link "choir_2_top:Out" "choir_mix:In 3")
        (link "choir_3_top:Out" "choir_mix:In 4")
        (link "choir_4_top:Out" "choir_mix:In 5")
        (link "choir_5_top:Out" "choir_mix:In 6")
        (link "choir_mix:Out" "choir_limiter:in")
      ];
    inputs = [ "choir_in:In" ];
    outputs = [ "choir_limiter:out" ];
  };
}
