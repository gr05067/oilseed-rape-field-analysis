window.REPORT_DATA = {
  "n_plots": 27,
  "treatments": [
    "AC",
    "CK",
    "OT"
  ],
  "descriptive": [
    {
      "treatment": "AC",
      "n": 9,
      "mean": 491.74888888888887,
      "sd": 48.29832047919586,
      "min": 419.82,
      "max": 551.65,
      "se": 16.09944015973195,
      "ci_low": 454.623513306075,
      "ci_high": 528.8742644717028
    },
    {
      "treatment": "CK",
      "n": 9,
      "mean": 397.2366666666667,
      "sd": 37.59731406630001,
      "min": 342.13,
      "max": 444.93,
      "se": 12.532438022100003,
      "ci_low": 368.33681276351416,
      "ci_high": 426.1365205698192
    },
    {
      "treatment": "OT",
      "n": 9,
      "mean": 862.4188888888889,
      "sd": 70.07250146177964,
      "min": 764.94,
      "max": 979.75,
      "se": 23.35750048725988,
      "ci_low": 808.5563961772343,
      "ci_high": 916.2813816005435
    }
  ],
  "emmeans": [
    {
      "treatment": "AC",
      "emmean": 491.74888888888887,
      "se": 18.570307487077564,
      "ci_low": 453.23642832874225,
      "ci_high": 530.2613494490355,
      "n": 9
    },
    {
      "treatment": "CK",
      "emmean": 397.2366666666667,
      "se": 18.570307487077564,
      "ci_low": 358.72420610652006,
      "ci_high": 435.7491272268133,
      "n": 9
    },
    {
      "treatment": "OT",
      "emmean": 862.4188888888889,
      "se": 18.570307487077564,
      "ci_low": 823.9064283287422,
      "ci_high": 900.9313494490356,
      "n": 9
    }
  ],
  "contrasts": [
    {
      "response": "seed_dry_yield",
      "stage": "all",
      "contrast": "AC - CK",
      "estimate": 94.512222,
      "estimate_scale": "difference",
      "ci_low": 1.212646,
      "ci_high": 187.811798,
      "p_value": 0.0467180843,
      "evidence": "supported_contrast",
      "conclusion": "调整后对比可检出：AC - CK = 94.5122（原记录单位）",
      "status": "fitted",
      "singular": false,
      "warnings": ""
    },
    {
      "response": "seed_dry_yield",
      "stage": "all",
      "contrast": "AC - OT",
      "estimate": -370.67,
      "estimate_scale": "difference",
      "ci_low": -463.969576,
      "ci_high": -277.370424,
      "p_value": 3.7e-09,
      "evidence": "supported_contrast",
      "conclusion": "调整后对比可检出：AC - OT = -370.6700（原记录单位）",
      "status": "fitted",
      "singular": false,
      "warnings": ""
    },
    {
      "response": "seed_dry_yield",
      "stage": "all",
      "contrast": "CK - OT",
      "estimate": -465.182222,
      "estimate_scale": "difference",
      "ci_low": -558.481798,
      "ci_high": -371.882646,
      "p_value": 1e-10,
      "evidence": "supported_contrast",
      "conclusion": "调整后对比可检出：CK - OT = -465.1822（原记录单位）",
      "status": "fitted",
      "singular": false,
      "warnings": ""
    }
  ],
  "anova": [
    {
      "term": "C(treatment)",
      "sum_sq": 1088169.9267629627,
      "df": 2.0,
      "F": 175.3016583582,
      "PR(>F)": 0.0
    },
    {
      "term": "C(block)",
      "sum_sq": 969.9785851852,
      "df": 2.0,
      "F": 0.1562613066,
      "PR(>F)": 0.8562766068
    },
    {
      "term": "Residual",
      "sum_sq": 68281.5513925926,
      "df": 22.0,
      "F": null,
      "PR(>F)": null
    }
  ],
  "diagnostics": [
    {
      "test": "Shapiro-Wilk",
      "statistic": 0.969,
      "p_value": 0.575
    },
    {
      "test": "Levene",
      "statistic": 2.0995,
      "p_value": 0.1445
    }
  ],
  "input_sha256": "fce2e9f70554d4086cba25a2f3037b331909971c2bcf53ab670dbdcb6c1e78ec",
  "unit": "亩/kg (as recorded, not converted)",
  "plots": [
    {
      "t": "CK",
      "b": "B1",
      "y": 433.16
    },
    {
      "t": "CK",
      "b": "B1",
      "y": 401.38
    },
    {
      "t": "CK",
      "b": "B1",
      "y": 342.13
    },
    {
      "t": "CK",
      "b": "B2",
      "y": 377.84
    },
    {
      "t": "CK",
      "b": "B2",
      "y": 411.19
    },
    {
      "t": "CK",
      "b": "B2",
      "y": 390.78
    },
    {
      "t": "CK",
      "b": "B3",
      "y": 444.93
    },
    {
      "t": "CK",
      "b": "B3",
      "y": 430.8
    },
    {
      "t": "CK",
      "b": "B3",
      "y": 342.92
    },
    {
      "t": "AC",
      "b": "B1",
      "y": 485.34
    },
    {
      "t": "AC",
      "b": "B1",
      "y": 540.27
    },
    {
      "t": "AC",
      "b": "B1",
      "y": 419.82
    },
    {
      "t": "AC",
      "b": "B2",
      "y": 458.66
    },
    {
      "t": "AC",
      "b": "B2",
      "y": 499.86
    },
    {
      "t": "AC",
      "b": "B2",
      "y": 551.65
    },
    {
      "t": "AC",
      "b": "B3",
      "y": 542.23
    },
    {
      "t": "AC",
      "b": "B3",
      "y": 430.41
    },
    {
      "t": "AC",
      "b": "B3",
      "y": 497.5
    },
    {
      "t": "OT",
      "b": "B1",
      "y": 812.15
    },
    {
      "t": "OT",
      "b": "B1",
      "y": 764.94
    },
    {
      "t": "OT",
      "b": "B1",
      "y": 979.75
    },
    {
      "t": "OT",
      "b": "B2",
      "y": 931.96
    },
    {
      "t": "OT",
      "b": "B2",
      "y": 855.88
    },
    {
      "t": "OT",
      "b": "B2",
      "y": 824.77
    },
    {
      "t": "OT",
      "b": "B3",
      "y": 794.98
    },
    {
      "t": "OT",
      "b": "B3",
      "y": 896.11
    },
    {
      "t": "OT",
      "b": "B3",
      "y": 901.23
    }
  ],
  "title": "油菜膨润土处理籽粒产量试验（2023）",
  "treat_labels": {
    "CK": "对照 CK",
    "AC": "每年连续添加 AC",
    "OT": "一次性添加 OT"
  }
};
