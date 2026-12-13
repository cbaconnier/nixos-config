{
  ladspa,
  lv2,
  builtin,
  link,
  lsp,
  ...
}:

# Ogre: a thick, hollow-chested, raspy brute speaking up close.
#   high-pass -> gate -> compressor -> pitch -4 semitones, formants lowered -> EQ
#   the mids are also overdriven and mixed back in for a guttural rasp.
# The size comes from the formants and the chest, not from depth: no deep pitch, no
# growl and no sub (those are the dragon).
{
  description = "Ogre";

  nodes = [
    (builtin "hp_in" "bq_highpass" {
      Freq = 80.0;
      Q = 0.7;
    })
    (lv2 "gate" "${lsp}gate_mono" {
      gt = 0.01; # threshold -40 dB
      gr = 0.001; # closed gate attenuation -60 dB
      at = 1.0;
      rt = 250.0;
      shpm = 2.0; # the gate only listens above 200 Hz, so low rumble cannot open it
      shpf = 200.0;
    })
    (lv2 "comp" "${lsp}compressor_mono" {
      cm = 0.0;
      al = 0.0631; # threshold -24 dB
      cr = 3.5;
      at = 10.0;
      rt = 150.0;
      kn = 0.5;
      mk = 2.0; # makeup +6 dB
    })
    # Negative formant warp lowers the formants: a big, thick mouth.
    (ladspa "pitch" "autotalent" "autotalent" {
      "Pitch shift (scale notes)" = -4.0;
      "Correction strength" = 0.0;
      "Pull to fixed pitch" = 0.0;
      "Formant correction" = 1.0;
      "Formant warp" = -0.4;
      Mix = 1.0;
      Bb = 0.0;
      Db = 0.0;
      Eb = 0.0;
      Gb = 0.0;
      Ab = 0.0;
    })
    (builtin "eq1" "bq_highpass" {
      Freq = 110.0;
      Q = 0.7;
    })
    (builtin "eq2" "bq_lowshelf" {
      Freq = 180.0;
      Q = 0.7;
      Gain = 4.0;
    })
    # Chest: a narrow resonance that booms.
    (builtin "chest" "bq_peaking" {
      Freq = 220.0;
      Q = 1.4;
      Gain = 5.0;
    })
    # Pulls the vowels towards a hollow "o".
    (builtin "hollow" "bq_peaking" {
      Freq = 450.0;
      Q = 1.0;
      Gain = 3.0;
    })
    # A little nasal honk.
    (builtin "eq3" "bq_peaking" {
      Freq = 900.0;
      Q = 1.0;
      Gain = 2.0;
    })
    (builtin "eq4" "bq_lowpass" {
      Freq = 5500.0;
      Q = 0.707;
    })
    # Only the mids are overdriven; lows would turn the rasp into a fuzzy rumble.
    (builtin "rasp_hp" "bq_highpass" {
      Freq = 500.0;
      Q = 0.707;
    })
    (ladspa "rasp" "foverdrive_1196" "foverdrive" { "Drive level" = 2.5; })
    (builtin "rasp_lp" "bq_lowpass" {
      Freq = 2200.0;
      Q = 0.707;
    })
    # Linear gains: voice 1.0, rasp 0.3.
    (builtin "mix" "mixer" {
      "Gain 1" = 1.0;
      "Gain 2" = 0.3;
    })
    # boost and alr are off: the limiter only limits, it does not raise quiet sounds
    (lv2 "limiter" "${lsp}limiter_mono" {
      g_in = 0.5;
      boost = 0.0;
      alr = 0.0;
      th = 0.708;
    })
  ];

  links = [
    (link "hp_in:Out" "gate:in")
    (link "gate:out" "comp:in")
    (link "comp:out" "pitch:Input")
    (link "pitch:Output" "eq1:In")
    (link "eq1:Out" "eq2:In")
    (link "eq2:Out" "chest:In")
    (link "chest:Out" "hollow:In")
    (link "hollow:Out" "eq3:In")
    (link "eq3:Out" "eq4:In")
    (link "eq4:Out" "rasp_hp:In")
    (link "rasp_hp:Out" "rasp:Input")
    (link "rasp:Output" "rasp_lp:In")
    (link "eq4:Out" "mix:In 1")
    (link "rasp_lp:Out" "mix:In 2")
    (link "mix:Out" "limiter:in")
  ];

  inputs = [ "hp_in:In" ];
  outputs = [ "limiter:out" ];
}
