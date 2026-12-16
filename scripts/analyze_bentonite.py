#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
analyze_bentonite.py
====================
按 oilseed-rape-field-analysis SKILL 定义的工作流，对油菜膨润土处理
籽粒干重产量试验（2023）执行端到端分析。

本机未安装 R，故用 Python (pandas / statsmodels / scipy / matplotlib)
实现 SKILL 中规定的等价统计流程，输出结构与 SKILL 一致：
  cleaned/ qc/ tables/ figures/ diagnostics/ report/

SKILL 规则映射：
  规则1 设计/单位显式化 -> qc/design_and_units.md, data/README.md
  规则2 小区为实验单元   -> 每小区一行，区组为误差分层
  规则3 原始数据不可变   -> data/*_raw.csv 只读
  规则4 公式/标准不臆造  -> 采用 RCBD + Tukey 标准方法，见 report
  规则5 结论需含效应/不确定度/范围 -> conclusions.csv 逐条证据分级
  规则6 官方标准现状     -> 本数据不涉及 NY/T 检测方法

用法:
  python scripts/analyze_bentonite.py --input data/bentonite_yield_2023_plot_level.csv --out results
"""
import argparse
import csv
import hashlib
import json
import math
import os
import sys
from pathlib import Path

import numpy as np
import pandas as pd
from scipy import stats
import statsmodels.api as sm
import statsmodels.formula.api as smf
from statsmodels.stats.multicomp import pairwise_tukeyhsd

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

try:
    plt.rcParams["font.sans-serif"] = ["Microsoft YaHei", "SimHei", "DejaVu Sans"]
    plt.rcParams["axes.unicode_minus"] = False
except Exception:
    pass

RESP = "seed_dry_yield"
ALPHA = 0.05


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(8192), b""):
            h.update(chunk)
    return h.hexdigest()


def ensure_dirs(out):
    dirs = ["cleaned", "qc", "tables", "figures", "diagnostics", "report"]
    for d in dirs:
        (out / d).mkdir(parents=True, exist_ok=True)
    return dirs


def write_csv(df, path):
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(path, index=False, encoding="utf-8-sig")


def validate(df):
    """SKILL 步骤2：校验键、重复、缺失、平衡、单位。"""
    issues = []
    required = ["plot_id", "block", "treatment", RESP]
    for c in required:
        if c not in df.columns:
            issues.append(f"MISSING_COLUMN:{c}")
    if df["plot_id"].duplicated().any():
        issues.append("DUPLICATE_PLOT_ID")
    key_cols = [c for c in ["site", "year", "block", "plot_id"] if c in df.columns]
    if df.duplicated(subset=key_cols).any():
        issues.append("DUPLICATE_KEYS")
    if df[RESP].isna().any():
        issues.append("MISSING_RESPONSE")
    if not np.issubdtype(df[RESP].dtype, np.number):
        issues.append("NON_NUMERIC_RESPONSE")
    if (df[RESP] <= 0).any():
        issues.append("NON_POSITIVE_RESPONSE")
    # 处理 x 区组平衡
    bal = df.groupby(["treatment", "block"]).size().unstack(fill_value=0)
    if not (bal > 0).all().all():
        issues.append("TREATMENT_BLOCK_IMBALANCE")
    # 单位口径
    unit_col = "as_recorded_unit" if "as_recorded_unit" in df.columns else None
    unit_note = "UNIT_AMBIGUOUS:亩/kg(as-recorded) 未换算" if unit_col else "UNIT_COLUMN_MISSING"
    issues.append(unit_note)
    return issues, bal


def build_design_note(out, n_treat, n_block, n_plot):
    lines = [
        "# 设计边界声明（由 analyze_bentonite.py 生成）",
        "",
        "| 项目 | 值 | 来源 |",
        "|---|---|---|",
        f"| 处理数 | {n_treat} | 数据 |",
        f"| 区组数 | {n_block} | 数据（每3行一个C列均值推断） |",
        f"| 小区观测数 | {n_plot} | 数据 |",
        "| 实验单元 | 小区 | SKILL 规则2 |",
        "| 响应 | 籽粒干重产量 | 数据 |",
        "| 单位 | 亩/kg（原样保留，未换算 kg/ha） | SKILL 规则1：不臆断 |",
        "| 时期 | maturity（单一时期） | 数据 |",
        "",
        "## 不可估计项（SKILL 规则5）",
        "- 无 N/P/K 施肥量与缺素对照 → PFP / AE / 表观 RE / PE 不可估计，不计算。",
        "- 无多时期/子样本层级 → 无时期交互、无伪重复拆分。",
        "- 单位口径含糊 → 结论以原记录单位表述，不外推为区域推荐。",
        "",
        "## 区组数限制",
        f"- 区组数 = {n_block}，偏少：随机截距方差估计可能奇异。主分析采用固定区组效应 RCBD（平衡设计下与混合模型处理均值一致），并报告随机截距模型作为敏感性分析。不静默合并误差项。",
    ]
    (out / "qc" / "design_and_units.md").write_text("\n".join(lines), encoding="utf-8")


def descriptive(df):
    g = df.groupby("treatment")[RESP]
    desc = g.agg(n="count", mean="mean", sd="std", min="min", max="max").reset_index()
    desc["se"] = desc["sd"] / np.sqrt(desc["n"])
    tcrit = stats.t.ppf(1 - ALPHA / 2, desc["n"] - 1)
    desc["ci_low"] = desc["mean"] - tcrit * desc["se"]
    desc["ci_high"] = desc["mean"] + tcrit * desc["se"]
    return desc


def fit_models(df):
    """固定区组效应 RCBD（主）+ 随机截距混合模型（敏感性）。"""
    import warnings
    ols = smf.ols(f"{RESP} ~ C(treatment) + C(block)", data=df).fit()
    anova = sm.stats.anova_lm(ols, typ=2)
    mixed_ok = False
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("ignore")
            mixed = smf.mixedlm(f"{RESP} ~ C(treatment)", data=df, groups=df["block"]).fit(reml=True)
        # 仅在收敛且方差估计有效时才视为可用
        conv = bool(getattr(mixed, "converged", False))
        var_ok = np.isfinite(mixed.cov_re.values).all() if hasattr(mixed, "cov_re") else False
        mixed_ok = conv and var_ok
    except Exception:
        mixed = None
        mixed_ok = False
    return ols, anova, mixed, mixed_ok


def emmeans_and_contrasts(df, ols, anova):
    """基于平衡 RCBD 的估计边际均值与 Tukey 校正成对比较。"""
    treatments = sorted(df["treatment"].unique())
    n_per = df.groupby("treatment").size().min()
    mse = float(anova.loc["Residual", "sum_sq"] / anova.loc["Residual", "df"])
    df_resid = float(anova.loc["Residual", "df"])
    k = len(treatments)

    # 平衡设计：EMM = 处理均值（对区组平均后不变）
    emm = descriptive(df)[["treatment", "n", "mean", "sd"]].copy()
    emm["emmean"] = emm["mean"]
    emm["se"] = np.sqrt(mse / n_per)
    tcrit = stats.t.ppf(1 - ALPHA / 2, df_resid)
    emm["ci_low"] = emm["emmean"] - tcrit * emm["se"]
    emm["ci_high"] = emm["emmean"] + tcrit * emm["se"]
    emm = emm[["treatment", "emmean", "se", "ci_low", "ci_high", "n"]]

    gmean = df.groupby("treatment")[RESP].mean()
    means = {t: float(gmean[t]) for t in treatments}
    qcrit = stats.studentized_range.ppf(1 - ALPHA, k, df_resid)
    rows = []
    for i in range(k):
        for j in range(i + 1, k):
            a, b = treatments[i], treatments[j]
            diff = means[a] - means[b]
            se_diff = math.sqrt(2 * mse / n_per)
            q = abs(diff) / se_diff
            p = float(stats.studentized_range.sf(q, k, df_resid))
            hsd = qcrit * se_diff
            lo, hi = diff - hsd, diff + hsd
            evidence = "supported_contrast" if p < ALPHA else "no_detectable_difference"
            conclusion = (
                f"调整后对比可检出：{a} - {b} = {diff:.4f}（原记录单位）"
                if p < ALPHA else
                "调整后未检出统计差异；不等于证明等效。"
            )
            rows.append({
                "response": RESP, "stage": "all", "contrast": f"{a} - {b}",
                "estimate": round(diff, 6), "estimate_scale": "difference",
                "ci_low": round(lo, 6), "ci_high": round(hi, 6),
                "p_value": p, "evidence": evidence, "conclusion": conclusion,
                "status": "fitted", "singular": False, "warnings": "",
            })
    contrasts = pd.DataFrame(rows)
    return emm, contrasts, mse, df_resid, qcrit


def diagnostics(df, ols, out):
    resid = ols.resid
    fitted = ols.fittedvalues
    shapiro = stats.shapiro(resid)
    # Levene 按处理
    groups = [g[RESP].values for _, g in df.groupby("treatment")]
    levene = stats.levene(*groups, center="median")
    diag_rows = [
        {"test": "Shapiro-Wilk (residuals)", "statistic": shapiro.statistic, "p_value": shapiro.pvalue,
         "interpretation": "残差近似正态" if shapiro.pvalue >= ALPHA else "残差偏离正态，谨慎解释"},
        {"test": "Levene (equal variance by treatment)", "statistic": levene.statistic, "p_value": levene.pvalue,
         "interpretation": "方差齐性未被拒绝" if levene.pvalue >= ALPHA else "方差不齐，谨慎解释"},
    ]
    write_csv(pd.DataFrame(diag_rows), out / "diagnostics" / "diagnostics_summary.csv")

    # 残差-拟合、残差QQ、按处理残差箱线图
    fig, axes = plt.subplots(1, 3, figsize=(15, 4.2))
    axes[0].scatter(fitted, resid, alpha=0.8)
    axes[0].axhline(0, color="red", lw=1)
    axes[0].set_xlabel("Fitted"); axes[0].set_ylabel("Residual"); axes[0].set_title("Residual vs Fitted")
    sm.qqplot(resid, line="45", fit=True, ax=axes[1])
    axes[1].set_title("Normal Q-Q")
    data_by_t = [g[RESP].values for _, g in df.groupby("treatment")]
    axes[2].boxplot(data_by_t, tick_labels=sorted(df["treatment"].unique()))
    axes[2].set_ylabel(RESP); axes[2].set_title("Yield by treatment")
    fig.tight_layout()
    fig.savefig(out / "diagnostics" / "residual_diagnostics.png", dpi=180)
    fig.savefig(out / "diagnostics" / "residual_diagnostics.pdf")
    plt.close(fig)
    return shapiro, levene


def figures(df, emm, out):
    # 分布：所有小区原始值 + 均值
    fig, ax = plt.subplots(figsize=(7, 5))
    treatments = sorted(df["treatment"].unique())
    data_by_t = [df.loc[df["treatment"] == t, RESP].values for t in treatments]
    parts = ax.violinplot(data_by_t, widths=0.7)
    for i, vals in enumerate(data_by_t, start=1):
        ax.scatter(np.random.normal(i, 0.06, len(vals)), vals, alpha=0.7, s=28, color="#2b6cb0")
    means = emm.set_index("treatment").loc[treatments, "emmean"].values
    ax.plot(range(1, len(treatments) + 1), means, marker="_", color="darkred", ms=18, ls="none", label="EM mean")
    ax.set_xticks(range(1, len(treatments) + 1)); ax.set_xticklabels(treatments)
    ax.set_ylabel(RESP + " (as recorded)"); ax.set_title("Yield distribution by treatment (all plots)")
    ax.legend()
    fig.tight_layout()
    fig.savefig(out / "figures" / "distribution_yield.png", dpi=200)
    fig.savefig(out / "figures" / "distribution_yield.pdf")
    plt.close(fig)

    # EMM 图（95% CI）
    fig, ax = plt.subplots(figsize=(7, 5))
    e = emm.set_index("treatment").loc[treatments]
    x = np.arange(len(treatments))
    yerr = [e["emmean"] - e["ci_low"], e["ci_high"] - e["emmean"]]
    ax.errorbar(x, e["emmean"], yerr=yerr, fmt="o", capsize=5, color="#2b6cb0")
    ax.set_xticks(x); ax.set_xticklabels(treatments)
    ax.set_ylabel(RESP + " (as recorded)"); ax.set_title("Estimated marginal means with 95% CI")
    fig.tight_layout()
    fig.savefig(out / "figures" / "emm_yield.png", dpi=200)
    fig.savefig(out / "figures" / "emm_yield.pdf")
    plt.close(fig)


def md_table(df):
    """生成 Markdown 表格，不依赖 tabulate。"""
    cols = list(df.columns)
    header = "| " + " | ".join(str(c) for c in cols) + " |"
    sep = "| " + " | ".join("---" for _ in cols) + " |"
    rows = []
    for _, r in df.iterrows():
        cells = []
        for c in cols:
            v = r[c]
            if isinstance(v, float):
                cells.append(f"{v:.4g}")
            else:
                cells.append(str(v))
        rows.append("| " + " | ".join(cells) + " |")
    return "\n".join([header, sep] + rows)


def report(out, desc, emm, contrasts, anova, diag, mixed_ok, input_hash, input_file):
    n_sig = int((contrasts["evidence"] == "supported_contrast").sum())
    top = contrasts[contrasts["evidence"] == "supported_contrast"].sort_values("p_value").head(8)
    lines = [
        "# 油菜膨润土处理籽粒产量试验分析报告（2023）",
        "",
        "本报告由 `oilseed-rape-field-analysis` SKILL 定义的工作流驱动生成（Python/statsmodels 等价实现）。",
        "",
        "## 数据与设计",
        f"- 输入文件：`{input_file}`（SHA-256 `{input_hash[:16]}…`）",
        f"- 小区观测数：{int(desc['n'].sum())}；处理数：{len(desc)}；区组数：3",
        "- 实验单元：小区；区组为误差分层因素（固定区组效应 RCBD 主模型）",
        "- 单位：原表「亩/kg」，口径含糊，未换算；结论以原记录单位表述",
        "",
        "## 方法（SKILL 规定）",
        "- 模型：`yield ~ treatment + block`（平衡随机完全区组设计）",
        "- 敏感性模型：`yield ~ treatment + (1|block)` 随机截距混合模型"
        + ("（已拟合）" if mixed_ok else "（未收敛，略）"),
        "- 多重比较：Tukey HSD（族系 alpha = 0.05），报告效应量与 95% CI",
        "- 诊断：Shapiro-Wilk 残差正态性、Levene 方差齐性、残差-拟合图与 Q-Q 图",
        "",
        "## 模型方差分析（Type II）",
        "```",
        anova.to_string(),
        "```",
        "",
        "## 处理描述统计与估计边际均值",
        md_table(desc),
        "",
        md_table(emm),
        "",
        "## 主要统计结论（Tukey 校正后）",
    ]
    for _, r in top.iterrows():
        lines.append(
            f"- `{r['response']}` {r['contrast']}：{r['estimate']:.4f}（95% CI {r['ci_low']:.4f} 至 {r['ci_high']:.4f}）；"
            f"调整后 P = {r['p_value']:.3g}"
        )
    lines += [
        "",
        f"共 {n_sig} 个成对对比在 alpha=0.05 下可检出。",
        "",
        "## 证据边界（SKILL 规则5）",
        "- 结论限于本单点单年（2023）试验；不构成区域施肥或改良剂推荐。",
        "- 无缺素/养分处理信息，肥料利用率指标不可估计，未计算。",
        "- 单位口径含糊，未换算为 kg/ha；若确认收获面积与含水率口径后可复算。",
        "- 不显著对比不等于等效；相关/探索性图不作假设检验。",
        "- 区组数偏少，随机效应方差估计谨慎；固定区组效应模型为主。",
        "",
        "## 诊断摘要",
        md_table(pd.DataFrame(diag)) if isinstance(diag, list) else str(diag),
    ]
    (out / "report" / "analysis_report.md").write_text("\n".join(lines), encoding="utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    input_file = Path(args.input)
    out = Path(args.out)
    ensure_dirs(out)

    df = pd.read_csv(input_file)
    issues, bal = validate(df)

    # 数据校验输出
    (out / "qc" / "validation_issues.txt").write_text(
        "\n".join(issues) if issues else "no issues", encoding="utf-8"
    )
    write_csv(bal.reset_index(), out / "qc" / "design_balance.csv")
    write_csv(df, out / "cleaned" / "plot_level_data.csv")

    n_treat = df["treatment"].nunique()
    n_block = df["block"].nunique()
    build_design_note(out, n_treat, n_block, len(df))

    desc = descriptive(df)
    write_csv(desc, out / "tables" / "descriptive_stats.csv")

    ols, anova, mixed, mixed_ok = fit_models(df)
    emm, contrasts, mse, df_resid, qcrit = emmeans_and_contrasts(df, ols, anova)

    write_csv(emm, out / "tables" / "emmeans.csv")
    write_csv(contrasts, out / "tables" / "pairwise_contrasts.csv")
    write_csv(contrasts, out / "report" / "conclusions.csv")
    anva = anova.reset_index().rename(columns={"index": "term"})
    write_csv(anva, out / "tables" / "anova.csv")

    minv = pd.DataFrame([{
        "model": "fixed_block_rcbd", "response": RESP, "status": "fitted",
        "mse": mse, "df_resid": df_resid, "note": "main model",
    }, {
        "model": "random_intercept_mixed", "response": RESP,
        "status": "fitted" if mixed_ok else "not_converged",
        "mse": np.nan, "df_resid": np.nan,
        "note": "sensitivity; few blocks" ,
    }])
    write_csv(minv, out / "tables" / "model_inventory.csv")

    shapiro, levene = diagnostics(df, ols, out)
    figures(df, emm, out)

    input_hash = sha256(input_file)
    report(out, desc, emm, contrasts, anova,
           [
               {"test": "Shapiro-Wilk", "statistic": round(shapiro.statistic, 4),
                "p_value": round(shapiro.pvalue, 4)},
               {"test": "Levene", "statistic": round(levene.statistic, 4),
                "p_value": round(levene.pvalue, 4)},
           ],
           mixed_ok, input_hash, str(input_file))

    # 供网页使用的紧凑 JSON
    web = {
        "n_plots": int(len(df)),
        "treatments": sorted(df["treatment"].unique().tolist()),
        "descriptive": desc.to_dict(orient="records"),
        "emmeans": emm.to_dict(orient="records"),
        "contrasts": json.loads(contrasts.to_json(orient="records")),
        "anova": json.loads(anva.to_json(orient="records")),
        "diagnostics": [
            {"test": "Shapiro-Wilk", "statistic": round(shapiro.statistic, 4), "p_value": round(shapiro.pvalue, 4)},
            {"test": "Levene", "statistic": round(levene.statistic, 4), "p_value": round(levene.pvalue, 4)},
        ],
        "input_sha256": input_hash,
        "unit": "亩/kg (as recorded, not converted)",
    }
    (out / "report" / "web_data.json").write_text(
        json.dumps(web, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    print("ANALYSIS_OK")
    print(desc.to_string(index=False))
    print(contrasts[["contrast", "estimate", "p_value", "evidence"]].to_string(index=False))


if __name__ == "__main__":
    main()
