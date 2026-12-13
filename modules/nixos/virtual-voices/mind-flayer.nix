{
  ladspa,
  lv2,
  builtin,
  link,
  lsp,
  ...
}:

# Mind flayer: a telepathic voice, dry and close, several thoughts speaking at once.
#   main      the voice lowered by 2 semitones
#   deep      -7 semitones, 30 ms late, slowly flanged (the wet undertone)
# Both branches go through a pitch shifter, so they share its latency.
let
  # Time-domain pitch shifter (see dragon): with all 12 notes allowed, one scale note is one
  # semitone; correction strength 0 leaves the pitch uncorrected.
  shifter =
    name: semitones:
    ladspa name "autotalent" "autotalent" {
      "Pitch shift (scale notes)" = semitones;
      "Correction strength" = 0.0;
      "Pull to fixed pitch" = 0.0;
      "Formant correction" = 0.0;
      Mix = 1.0;
      Bb = 0.0;
      Db = 0.0;
      Eb = 0.0;
      Gb = 0.0;
      Ab = 0.0;
    };
  delay =
    name: seconds:
    (builtin name "delay" { "Delay (s)" = seconds; })
    // {
      config."max-delay" = 0.1;
    };
in
{
  description = "Mind flayer";

  nodes = [
    (builtin "hp_in" "bq_highpass" {
      Freq = 90.0;
      Q = 0.7;
    })
    (lv2 "gate" "${lsp}gate_mono" {
      gt = 0.0032; # threshold -50 dB
      gr = 0.001; # closed gate attenuation -60 dB
      at = 1.0;
      rt = 200.0;
      shpm = 2.0; # the gate only listens above 200 Hz, so low rumble cannot open it
      shpf = 200.0;
    })
    (lv2 "comp" "${lsp}compressor_mono" {
      cm = 0.0;
      al = 0.0631; # threshold -24 dB
      cr = 4.0;
      at = 8.0;
      rt = 120.0;
      kn = 0.5;
      mk = 2.0; # makeup +6 dB
    })
    (shifter "main" (-2.0))
    (shifter "deep" (-7.0))
    (delay "deep_late" 0.03)
    (ladspa "deep_wet" "flanger_1191" "flanger" {
      "Delay base (ms)" = 8.0;
      "Max slowdown (ms)" = 3.0;
      "LFO frequency (Hz)" = 0.2;
      Feedback = 0.3;
    })
    # Linear gains: main 1.0, deep 0.5.
    (builtin "mix" "mixer" {
      "Gain 1" = 1.0;
      "Gain 2" = 0.5;
    })
    # Close and intimate: a little warmth, no air.
    (builtin "eq1" "bq_peaking" {
      Freq = 250.0;
      Q = 1.0;
      Gain = 2.0;
    })
    (builtin "eq2" "bq_highshelf" {
      Freq = 6000.0;
      Q = 0.7;
      Gain = -3.0;
    })
    # boost and alr are off: the limiter only limits, it does not raise quiet sounds
    (lv2 "limiter" "${lsp}limiter_mono" {
      g_in = 1.0;
      boost = 0.0;
      alr = 0.0;
      th = 0.708;
    })
  ];

  links = [
    (link "hp_in:Out" "gate:in")
    (link "gate:out" "comp:in")
    (link "comp:out" "main:Input")
    (link "comp:out" "deep:Input")
    (link "deep:Output" "deep_late:In")
    (link "deep_late:Out" "deep_wet:Input")
    (link "main:Output" "mix:In 1")
    (link "deep_wet:Output" "mix:In 2")
    (link "mix:Out" "eq1:In")
    (link "eq1:Out" "eq2:In")
    (link "eq2:Out" "limiter:in")
  ];

  inputs = [ "hp_in:In" ];
  outputs = [ "limiter:out" ];
}
