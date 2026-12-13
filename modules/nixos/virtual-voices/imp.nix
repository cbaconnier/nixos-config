{
  ladspa,
  lv2,
  builtin,
  link,
  lsp,
  ...
}:

# Imp: a small, sly, nasal creature.
#   high-pass -> gate -> compressor -> pitch +4 semitones, formants raised -> nasal EQ
#   mixed with a thin rasp on the upper mids.
{
  description = "Imp";

  nodes = [
    (builtin "hp_in" "bq_highpass" {
      Freq = 250.0;
      Q = 0.707;
    })
    (lv2 "gate" "${lsp}gate_mono" {
      gt = 0.0032; # threshold -50 dB
      gr = 0.001; # closed gate attenuation -60 dB
      at = 1.0;
      rt = 150.0;
      shpm = 2.0; # the gate only listens above 200 Hz, so low rumble cannot open it
      shpf = 200.0;
    })
    (lv2 "comp" "${lsp}compressor_mono" {
      cm = 0.0;
      al = 0.0631; # threshold -24 dB
      cr = 4.0;
      at = 5.0;
      rt = 100.0;
      kn = 0.5;
      mk = 2.51; # makeup +8 dB
    })
    # Positive formant warp raises the formants: a smaller creature.
    (ladspa "pitch" "autotalent" "autotalent" {
      "Pitch shift (scale notes)" = 4.0;
      "Correction strength" = 0.0;
      "Pull to fixed pitch" = 0.0;
      "Formant correction" = 1.0;
      "Formant warp" = 0.5;
      Mix = 1.0;
      Bb = 0.0;
      Db = 0.0;
      Eb = 0.0;
      Gb = 0.0;
      Ab = 0.0;
    })
    (builtin "nasal" "bq_peaking" {
      Freq = 2000.0;
      Q = 1.2;
      Gain = 5.0;
    })
    (builtin "eq" "bq_highshelf" {
      Freq = 5000.0;
      Q = 0.7;
      Gain = 2.0;
    })
    (builtin "rasp_hp" "bq_highpass" {
      Freq = 900.0;
      Q = 0.707;
    })
    (ladspa "rasp" "foverdrive_1196" "foverdrive" { "Drive level" = 2.5; })
    (builtin "rasp_lp" "bq_lowpass" {
      Freq = 3500.0;
      Q = 0.707;
    })
    # Linear gains: voice 1.0, rasp 0.25.
    (builtin "mix" "mixer" {
      "Gain 1" = 1.0;
      "Gain 2" = 0.25;
    })
    # boost and alr are off: the limiter only limits, it does not raise quiet sounds
    (lv2 "limiter" "${lsp}limiter_mono" {
      g_in = 1.3;
      boost = 0.0;
      alr = 0.0;
      th = 0.708;
    })
  ];

  links = [
    (link "hp_in:Out" "gate:in")
    (link "gate:out" "comp:in")
    (link "comp:out" "pitch:Input")
    (link "pitch:Output" "nasal:In")
    (link "nasal:Out" "eq:In")
    (link "eq:Out" "mix:In 1")
    (link "eq:Out" "rasp_hp:In")
    (link "rasp_hp:Out" "rasp:Input")
    (link "rasp:Output" "rasp_lp:In")
    (link "rasp_lp:Out" "mix:In 2")
    (link "mix:Out" "limiter:in")
  ];

  inputs = [ "hp_in:In" ];
  outputs = [ "limiter:out" ];
}
