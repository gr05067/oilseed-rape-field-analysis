(function () {
  "use strict";
  var D = window.REPORT_DATA;
  if (!D) return;

  var COLORS = { CK: "#718096", AC: "#dd6b20", OT: "#2b6cb0" };
  var LABELS = D.treat_labels || { CK: "CK", AC: "AC", OT: "OT" };
  var order = ["CK", "AC", "OT"].filter(function (t) {
    return D.treatments.indexOf(t) >= 0;
  });

  function el(id) { return document.getElementById(id); }
  function fmt(x, d) { return Number(x).toLocaleString("zh-CN", { minimumFractionDigits: d, maximumFractionDigits: d }); }
  function pstr(p) { return p < 0.001 ? p.toExponential(2) : fmt(p, 4); }

  // KPI
  var ot = D.emmeans.filter(function (e) { return e.treatment === "OT"; })[0];
  var ck = D.emmeans.filter(function (e) { return e.treatment === "CK"; })[0];
  var pct = ((ot.emmean - ck.emmean) / ck.emmean) * 100;
  el("kpis").innerHTML = [
    kpi(D.n_plots, "小区观测数"),
    kpi("3 × 3", "处理 × 区组"),
    kpi("+" + fmt(pct, 1) + "%", "OT 相对 CK 增产"),
    kpi("3 / 3", "显著对比 / 总对比")
  ].join("");
  function kpi(v, l) { return '<div class="kpi"><div class="v">' + v + '</div><div class="l">' + l + "</div></div>"; }

  // Workflow steps
  var steps = [
    ["确定需求", "明确三点产量比较与估测量，分析前锁定对比"],
    ["数据校验", "键/重复/缺失/单位/区组平衡检查"],
    ["变量与派生", "小区为单元，原样保留单位，不做臆断换算"],
    ["探索分析", "全部小区原始分布 + 处理描述统计"],
    ["模型拟合", "RCBD 固定区组效应 + 随机截距敏感性模型"],
    ["多重比较", "Tukey HSD 校正，报告效应量与 95% CI"],
    ["诊断", "残差正态性、方差齐性、残差图"],
    ["证据分级", "区分可检出/不可检出，写明证据边界"],
    ["发布", "静态网页部署到 GitHub Pages"]
  ];
  el("flow").innerHTML = steps.map(function (s, i) {
    return '<div class="step"><span class="n">' + (i + 1) + '</span><span class="t">' + s[0] +
      '</span><div class="d">' + s[1] + "</div></div>";
  }).join("");

  // Design cards
  el("designCards").innerHTML = [
    card("处理数", "3 (CK / AC / OT)"),
    card("区组数", "3 (B1–B3)"),
    card("每处理小区", "9"),
    card("实验单元", "小区")
  ].join("");
  function card(l, v) { return '<div class="card"><div class="l">' + l + '</div><div class="v">' + v + "</div></div>"; }

  // QC
  el("qc").innerHTML =
    "<table><thead><tr><th>检查项</th><th>结果</th></tr></thead><tbody>" +
    row("唯一键 / 重复小区", "通过：无重复 plot_id") +
    row("缺失与响应值", "通过：无缺失，27 个正值") +
    row("处理 × 区组平衡", "通过：每处理每区组 3 小区") +
    row("残差 Shapiro-Wilk", "p = " + pstr(D.diagnostics[0].p_value) + "（近似正态）") +
    row("Levene 方差齐性", "p = " + pstr(D.diagnostics[1].p_value) + "（未拒绝齐性）") +
    row("单位口径", "待核：亩/kg(as-recorded)，未换算") +
    "</tbody></table>";

  function row(a, b, cls) {
    return "<tr><td>" + a + '</td><td class="' + (cls || "") + '">' + b + "</td></tr>";
  }

  // Distribution chart (native SVG)
  function distributionChart() {
    var W = 900, H = 340, pad = { l: 60, r: 20, t: 20, b: 48 };
    var vals = D.plots.map(function (p) { return p.y; });
    var ymin = Math.floor(Math.min.apply(null, vals) / 100) * 100 - 20;
    var ymax = Math.ceil(Math.max.apply(null, vals) / 100) * 100 + 20;
    var x = function (i) { return pad.l + (i + 1) * (W - pad.l - pad.r) / (order.length + 1); };
    var y = function (v) { return pad.t + (H - pad.t - pad.b) * (1 - (v - ymin) / (ymax - ymin)); };
    var s = '<svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="处理分布">';
    // grid + y axis
    for (var g = ymin; g <= ymax; g += 200) {
      s += '<line x1="' + pad.l + '" x2="' + (W - pad.r) + '" y1="' + y(g) + '" y2="' + y(g) +
        '" stroke="#edf0f3"/>';
      s += '<text x="' + (pad.l - 8) + '" y="' + (y(g) + 4) + '" text-anchor="end" font-size="11" fill="#718096">' + g + "</text>";
    }
    s += '<text x="14" y="' + (H / 2) + '" transform="rotate(-90 14 ' + (H / 2) +
      ')" text-anchor="middle" font-size="12" fill="#4a5568">籽粒产量（原记录单位）</text>';
    // points per treatment
    order.forEach(function (t, i) {
      var pts = D.plots.filter(function (p) { return p.t === t; });
      // jitter
      var j = 0;
      pts.forEach(function (p) {
        var jx = x(i) + ((j % 3) - 1) * 12;
        s += '<circle cx="' + jx + '" cy="' + y(p.y) + '" r="5" fill="' + COLORS[t] +
          '" fill-opacity="0.75" stroke="#fff"/>';
        j++;
      });
      // EMM line
      var e = D.emmeans.filter(function (m) { return m.treatment === t; })[0];
      if (e) {
        s += '<line x1="' + (x(i) - 20) + '" x2="' + (x(i) + 20) + '" y1="' + y(e.emmean) +
          '" y2="' + y(e.emmean) + '" stroke="#1a365d" stroke-width="3"/>';
      }
      s += '<text x="' + x(i) + '" y="' + (H - 22) + '" text-anchor="middle" font-size="13" fill="#2d3748">' +
        LABELS[t] + "</text>";
    });
    s += "</svg>";
    s += '<div class="legend">' + order.map(function (t) {
      return '<span><i style="background:' + COLORS[t] + '"></i>' + LABELS[t] + "</span>";
    }).join("") + "<span>横线 = 估计边际均值</span></div>";
    return s;
  }
  el("distChart").innerHTML = distributionChart();

  // EMM chart with CI
  function emmChart() {
    var W = 900, H = 320, pad = { l: 60, r: 20, t: 20, b: 48 };
    var lo = Math.min.apply(null, D.emmeans.map(function (e) { return e.ci_low; })) - 20;
    var hi = Math.max.apply(null, D.emmeans.map(function (e) { return e.ci_high; })) + 20;
    var y = function (v) { return pad.t + (H - pad.t - pad.b) * (1 - (v - lo) / (hi - lo)); };
    var s = '<svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="估计边际均值">';
    for (var g = Math.ceil(lo / 200) * 200; g <= hi; g += 200) {
      s += '<line x1="' + pad.l + '" x2="' + (W - pad.r) + '" y1="' + y(g) + '" y2="' + y(g) + '" stroke="#edf0f3"/>';
      s += '<text x="' + (pad.l - 8) + '" y="' + (y(g) + 4) + '" text-anchor="end" font-size="11" fill="#718096">' + g + "</text>";
    }
    order.forEach(function (t, i) {
      var cx = pad.l + (i + 1) * (W - pad.l - pad.r) / (order.length + 1);
      var e = D.emmeans.filter(function (m) { return m.treatment === t; })[0];
      if (!e) return;
      s += '<line x1="' + cx + '" x2="' + cx + '" y1="' + y(e.ci_low) + '" y2="' + y(e.ci_high) +
        '" stroke="' + COLORS[t] + '" stroke-width="2"/>';
      s += '<line x1="' + (cx - 12) + '" x2="' + (cx + 12) + '" y1="' + y(e.ci_low) + '" y2="' + y(e.ci_low) + '" stroke="' + COLORS[t] + '" stroke-width="2"/>';
      s += '<line x1="' + (cx - 12) + '" x2="' + (cx + 12) + '" y1="' + y(e.ci_high) + '" y2="' + y(e.ci_high) + '" stroke="' + COLORS[t] + '" stroke-width="2"/>';
      s += '<circle cx="' + cx + '" cy="' + y(e.emmean) + '" r="6" fill="' + COLORS[t] + '"/>';
      s += '<text x="' + cx + '" y="' + (y(e.emmean) - 14) + '" text-anchor="middle" font-size="12" fill="#2d3748">' + fmt(e.emmean, 1) + "</text>";
      s += '<text x="' + cx + '" y="' + (H - 22) + '" text-anchor="middle" font-size="13" fill="#2d3748">' + LABELS[t] + "</text>";
    });
    s += "</svg>";
    return s;
  }
  el("emmChart").innerHTML = emmChart();

  // EMM table
  el("emmTable").innerHTML =
    "<table><thead><tr><th>处理</th><th>EMM</th><th>SE</th><th>95% CI 下限</th><th>95% CI 上限</th><th>n</th></tr></thead><tbody>" +
    order.map(function (t) {
      var e = D.emmeans.filter(function (m) { return m.treatment === t; })[0];
      return "<tr><td>" + LABELS[t] + "</td><td>" + fmt(e.emmean, 2) + "</td><td>" + fmt(e.se, 2) +
        "</td><td>" + fmt(e.ci_low, 2) + "</td><td>" + fmt(e.ci_high, 2) + "</td><td>" + e.n + "</td></tr>";
    }).join("") + "</tbody></table>";

  // ANOVA table
  el("anovaTable").innerHTML =
    "<table><thead><tr><th>项</th><th>平方和</th><th>df</th><th>F</th><th>P</th></tr></thead><tbody>" +
    D.anova.map(function (a) {
      var p = a["PR(>F)"];
      return "<tr><td>" + a.term + "</td><td>" + fmt(a.sum_sq, 1) + "</td><td>" + a.df +
        "</td><td>" + (a.F == null ? "—" : fmt(a.F, 2)) + "</td><td>" + (p == null ? "—" : pstr(p)) + "</td></tr>";
    }).join("") + "</tbody></table>";

  // Contrast table
  el("contrastTable").innerHTML =
    "<table><thead><tr><th>对比</th><th>差值</th><th>95% CI</th><th>调整后 P</th><th>证据</th></tr></thead><tbody>" +
    D.contrasts.map(function (c) {
      var sig = c.evidence === "supported_contrast";
      return "<tr><td>" + c.contrast + "</td><td>" + fmt(c.estimate, 2) + "</td><td>[" + fmt(c.ci_low, 2) +
        ", " + fmt(c.ci_high, 2) + "]</td><td>" + pstr(c.p_value) + '</td><td class="' + (sig ? "sig" : "") + '">' +
        (sig ? "可检出 ✓" : "未检出") + "</td></tr>";
    }).join("") + "</tbody></table>";

  // Diagnostics
  el("diagTable").innerHTML =
    "<table><thead><tr><th>检验</th><th>统计量</th><th>P 值</th><th>结论</th></tr></thead><tbody>" +
    D.diagnostics.map(function (d) {
      return "<tr><td>" + d.test + "</td><td>" + fmt(d.statistic, 3) + "</td><td>" + fmt(d.p_value, 4) +
        "</td><td>" + (d.p_value >= 0.05 ? "通过" : "需谨慎") + "</td></tr>";
    }).join("") + "</tbody></table>";

  // Conclusion
  el("conclusionBox").innerHTML =
    '<div class="conclusion"><div class="big">一次性施用膨润土（OT）显著提高油菜籽粒产量</div>' +
    "<p>相较对照，OT 增产 <b>" + fmt(ot.emmean - ck.emmean, 2) + "</b>（原记录单位，约 +" + fmt(pct, 1) +
    "%）；每年连续添加（AC）亦高于对照 <b>+94.51</b>，但明显低于 OT。三项成对比较在 Tukey 校正后均显著，属预设的确证性证据。</p></div>";

  el("hash").textContent = D.input_sha256;
})();
