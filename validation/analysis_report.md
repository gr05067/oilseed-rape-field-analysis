# 油菜田间试验分析报告

本报告由 `oilseed-rape-field-analysis` 技能自动生成。

## 数据与设计

- 输入文件：`C:/Users/admin/Documents/Codex/2026-12-14/111/work/example_trial_data_v4.csv`
- 行数：64；小区-时期分析记录数：64
- 处理列：`treatment`；区组列：`block`；时期列：`stage`
- QC 问题数：1。详见 `qc/validation_issues.txt`。

## 模型

- 模型状态：25 fitted (1 with warnings); 0 failed; 0 skipped.
- 调整后显著对比数（alpha = 0.05）：72
- 模型参数、ANOVA、估计边际均值和成对比较分别见 `tables/`。
- 残差诊断图见 `diagnostics/`；模型失败或奇异时，不得据其输出作强结论。

## 主要统计结论

- `raw_count_leaf_count`，N0 / N270：0.7113 (ratio), 95% CI 0.6395 to 0.7912；调整后 P = 4.763e-14。
- `harvest_yield_kg_ha`，N0 - N270：-1474 (difference), 95% CI -1741 to -1206；调整后 P = 4.922e-13 [model caution]。
- `dry_matter_g_m2`，N0 - N270：-54.5 (difference), 95% CI -68.35 to -40.66；调整后 P = 5.61e-10 [model caution]。
- `raw_count_leaf_count`，N0 / N180：0.7645 (ratio), 95% CI 0.6866 to 0.8512；调整后 P = 8.106e-10。
- `theoretical_seed_yield_kg_ha`，N0 - N270：-1355 (difference), 95% CI -1709 to -1002；调整后 P = 9.591e-10 [model caution]。
- `raw_count_leaf_count`，N270 / N90：1.292 (ratio), 95% CI 1.164 to 1.436；调整后 P = 2.047e-09。
- `harvest_yield_kg_ha`，N270 - N90：964.8 (difference), 95% CI 697.5 to 1232；调整后 P = 3.118e-09 [model caution]。
- `leaves_per_plant`，N0 - N270：-0.9877 (difference), 95% CI -1.262 to -0.7131；调整后 P = 3.342e-09 [model caution]。
- `seed_dry_kg_ha`，N0 - N270：-1511 (difference), 95% CI -1960 to -1062；调整后 P = 1.189e-08 [model caution]。
- `leaf_density_m2`，N0 - N270：-85.62 (difference), 95% CI -113.2 to -58.01；调整后 P = 5.476e-08 [model caution]。
- `total_n_kg_ha`，N0 - N270：-60.41 (difference), 95% CI -80.12 to -40.7；调整后 P = 6.768e-08 [model caution]。
- `dry_matter_g_m2`，N270 - N90：42.42 (difference), 95% CI 28.58 to 56.27；调整后 P = 6.812e-08 [model caution]。

## 证据边界

- 处理推断基于小区层级；样方和单株被视作子样本。
- 未标记有效对照时，AE 和表观 RE 不计算；缺素处理不足时，P、K 效率也不能解释为完整肥料利用率。
- 成熟期茎秆、角壳和籽粒的养分积累不等同于包含落叶的全季最大吸收量。
- 统计不显著不能证明处理等效；相关、PCA 或热图属于探索性证据。
- 单点单年试验不能直接外推为区域施肥推荐。

## 关键资料

- Diepenbrock (2000), https://doi.org/10.1016/S0378-4290(00)00082-4
- Dobermann (2005), https://www.fertilizer.org/wp-content/uploads/2023/01/2005_ag_frankfurt_dobermann.pdf
- Bates et al. (2015), https://doi.org/10.18637/jss.v067.i01
- `emmeans` official documentation, https://cran.r-project.org/package=emmeans
- NY/T 2419-2013, NY/T 2420-2013, NY/T 2421-2013, and NY/T 2911-2025

## 输出清单

- `cleaned/`：清洗后的逐行数据、小区-时期数据和变量字典。
- `qc/`：缺失、设计平衡和验证问题。
- `tables/`：描述统计、ANOVA、模型清单、EMM、成对比较、NUE 指标。
- `figures/`：分布图、EMM 图和探索性相关热图。
- `diagnostics/`：残差诊断和 DHARMa 结果。
- `report/conclusions.csv`：逐项证据与限制。
