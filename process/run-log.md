# 运行日志（油莱膨润土处理籽粒产量试验）

## 需求与来源
- 科研需求：比较膨润土三种施用方式（CK 对照 / AC 每年连续添加 / OT 一次性添加）对油菜籽粒干重产量的影响。
- 数据来源：用户提供的 2023 年田间试验表格截图；逐格转录为原始数据，SHA-256 见下。
- 自建 SKILL：`skill/oilseed-rape-field-analysis/SKILL.md`（仓库内已有），本次严格按其工作流与操作规则执行。

## 执行环境差异（如实记录）
- SKILL 的 Reference 实现为 R（`scripts/analyze_trial.R`，依赖 lme4/emmeans 等）。本机未安装 R。
- 采用 Python（pandas / statsmodels / scipy / matplotlib）实现 SKILL 规定的**等价统计流程**，脚本见 `scripts/analyze_bentonite.py`。
- 等价性：小区为实验单元、平衡 RCBD（固定区组效应）为主模型、随机截距混合模型为敏感性模型、Tukey HSD 多重比较、残差正态性与方差齐性诊断、逐条证据分级。

## 执行步骤与时间线
1. 数据转录：截图 27 个小区产量值逐格核对，`data/bentonite_yield_2023_raw.csv`（不可变原始副本）。
2. 设计判定：由「每 3 行对应一个区组均值」判定 3 区组 × 每处理 3 小区；标准化到 `data/bentonite_yield_2023_plot_level.csv`。
3. 显式化缺失事实与决策：单位口径含糊不换算、区组划分依据、肥料效率不可估计——写入 `data/README.md` 与 `results/qc/design_and_units.md`。
4. 校验：`validate()` 检查唯一键、重复、缺失、正值、处理×区组平衡、单位——见 `results/qc/validation_issues.txt`、`design_balance.csv`。
5. 探索：`descriptive()` 产出处理描述统计——`results/tables/descriptive_stats.csv`。
6. 建模：固定区组效应 RCBD（主）+ 随机截距混合模型（因区组仅 3 个未收敛，作为敏感性略过）——`results/tables/anova.csv`、`model_inventory.csv`。
7. 多重比较：Tukey HSD（族系 α=0.05），效应量与 95% CI——`results/tables/emmeans.csv`、`pairwise_contrasts.csv`。
8. 诊断：Shapiro p=0.575、Levene p=0.1445；残差图与 Q-Q 图——`results/diagnostics/`。
9. 报告：`results/report/analysis_report.md`、`conclusions.csv`、`web_data.json`。
10. 可视化：原生 SVG 网页（`docs/index.html` + `docs/app.js` + `docs/data.js`），部署到 GitHub Pages。

## 输入文件指纹（可复现性）
- `data/bentonite_yield_2023_plot_level.csv` SHA-256:
  `fce2e9f70554d4086cba25a2f3037b331909971c2bcf53ab670dbdcb6c1e78ec`

## 关键结果
- 处理均值（原记录单位）：CK 397.24，AC 491.75，OT 862.42。
- 方差分析：处理效应 F(2,22)=175.30，P≈3.0e-14；区组效应不显著（P=0.856）。
- Tukey 校正成对比较（差值，95% CI，P）：
  - OT − CK = +465.18 [371.88, 558.48], P≈1.0e-10
  - OT − AC = +370.67 [277.37, 463.97], P≈3.7e-09
  - AC − CK = +94.51 [1.21, 187.81], P=0.0467
- 结论：OT > AC > CK，三项均显著；限于单点单年，单位口径待核，不构成区域推荐。

## 边界与限制
- 未换算为 kg/ha（单位口径含糊）。
- 无缺素对照，肥料利用率指标不可估计。
- 区组数偏少，随机效应估计不稳定，以固定区组效应为主。
