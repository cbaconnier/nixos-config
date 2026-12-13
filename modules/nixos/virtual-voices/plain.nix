{
  lv2,
  builtin,
  link,
  lsp,
  ...
}:

# Plain: the natural voice, to be heard in an environment.
#   high-pass -> gate -> compressor -> EQ -> limiter
# Same cleanup as the EasyEffects preset of the ATR2100x, which cannot sit after an
# environment: its gate would cut the reverb tail and its compressor would raise it.
{
  description = "Plain";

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
    })
    (lv2 "comp" "${lsp}compressor_mono" {
      cm = 0.0;
      al = 0.1; # threshold -20 dB
      cr = 4.0;
      at = 5.0;
      rt = 75.0;
      kn = 0.5;
      mk = 2.0; # makeup +6 dB
    })
    (builtin "eq1" "bq_peaking" {
      Freq = 110.0;
      Q = 1.0;
      Gain = -4.0;
    })
    (builtin "eq2" "bq_peaking" {
      Freq = 1500.0;
      Q = 0.8;
      Gain = 3.0;
    })
    (builtin "eq3" "bq_peaking" {
      Freq = 3500.0;
      Q = 0.7;
      Gain = 2.0;
    })
    (builtin "eq4" "bq_highshelf" {
      Freq = 9000.0;
      Q = 0.7;
      Gain = 2.0;
    })
    # boost and alr are off: the limiter only limits, it does not raise quiet sounds
    (lv2 "limiter" "${lsp}limiter_mono" {
      g_in = 1.5;
      boost = 0.0;
      alr = 0.0;
      th = 0.708;
    })
  ];

  links = [
    (link "hp_in:Out" "gate:in")
    (link "gate:out" "comp:in")
    (link "comp:out" "eq1:In")
    (link "eq1:Out" "eq2:In")
    (link "eq2:Out" "eq3:In")
    (link "eq3:Out" "eq4:In")
    (link "eq4:Out" "limiter:in")
  ];

  inputs = [ "hp_in:In" ];
  outputs = [ "limiter:out" ];
}
