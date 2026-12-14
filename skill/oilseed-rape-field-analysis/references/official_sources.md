# Official sources and method references

Use this list as a source map. Prefer the linked primary source or official documentation when explaining a method. Do not cite a source for a claim it does not support.

## Oilseed rape and yield formation

1. Diepenbrock, W. (2000). Yield analysis of winter oilseed rape (*Brassica napus* L.): a review. *Field Crops Research*, 67, 35-49. https://doi.org/10.1016/S0378-4290(00)00082-4  
   Use for yield-component logic, dry-matter production, harvest index, and the distinction between biological and economic yield.

2. Angadi, S. V., Cutforth, H. W., McConkey, B. G., & Gan, Y. (2003). Yield adjustment by canola grown at different plant populations under semiarid conditions. *Crop Science*, 43, 1358-1366. https://doi.org/10.2135/cropsci2003.1358  
   Use when interpreting plant-density compensation through pods per plant; do not assume all yield components respond equally.

3. 左青松等 (2014). 施氮量对油菜氮素积累和运转及氮素利用率的影响. 《作物学报》, 40(3), 511-518. https://doi.org/10.3724/SP.J.1006.2014.00511  
   Chinese reference for nitrogen accumulation, translocation, and nitrogen-use metrics in rapeseed.

## Nutrient accumulation and fertilizer efficiency

4. Sieling, K., & Kage, H. (2010). Efficient N management using winter oilseed rape. A review. *Agronomy for Sustainable Development*, 30, 271-279. https://doi.org/10.1051/agro/2009036  
   Use for the crop-specific context of nitrogen supply, uptake, yield response, and management.

5. Dobermann, A. (2005). *Nitrogen Use Efficiency - State of the Art*. International Fertilizer Association workshop paper. https://www.fertilizer.org/wp-content/uploads/2023/01/2005_ag_frankfurt_dobermann.pdf  
   Primary definitions for agronomic efficiency, apparent recovery efficiency, physiological efficiency, and related nutrient-use metrics.

6. Li, H., Lu, J., Ren, T., Li, X., & Cong, R. (2017). Nutrient efficiency of winter oilseed rape in an intensive cropping system: a regional analysis. *Pedosphere*, 27, 364-370. https://doi.org/10.1016/S1002-0160(17)60324-2  
   Use for combined N/P/K efficiency and nutrient uptake-yield relationships.

7. Ren, T., Zou, J., Wang, Y., Li, X. K., Cong, R. H., & Lu, J. W. (2016). Estimating nutrient requirements for winter oilseed rape based on QUEFTS analysis. *The Journal of Agricultural Science*, 154, 425-437. https://doi.org/10.1017/S0021859615000301  
   Use only when the data cover an adequate yield/uptake range and the objective is nutrient-requirement modeling or target-yield prediction.

8. He, H. et al. (2017). Genotypic variation in nitrogen utilization efficiency of oilseed rape under contrasting N supply in pot and field experiments. *Frontiers in Plant Science*, 8, 1825. https://doi.org/10.3389/fpls.2017.01825  
   Example of combining correlation and principal-component exploration with agronomic N-efficiency traits.

9. Malagoli, P., Laine, P., Rossato, L., & Ourry, A. (2005). Dynamics of nitrogen uptake and mobilization in field-grown winter oilseed rape from stem extension to harvest. *Annals of Botany*. https://europepmc.org/article/MED/15701662  
   Use to justify the limitation that mature stem/pod/seed samples omit nitrogen returned to the soil in fallen leaves.

## Experimental design and statistical modeling

10. Gomez, K. A., & Gomez, A. A. (1984). *Statistical Procedures for Agricultural Research*, 2nd ed. Wiley. https://archive.org/details/statisticalproce00gome  
    Field-experiment designs, randomized blocks, split plots, multiple comparisons, and missing data.

11. Welham, S. J., Gezan, S. A., Clark, S. J., & Mead, A. (2014). *Statistical Methods in Biology: Design and Analysis of Experiments and Regression*. CRC Press.  
    Modern treatment of blocking, random effects, split-plot structure, repeated measurements, and model diagnostics.

12. Bates, D., Mächler, M., Bolker, B., & Walker, S. (2015). Fitting linear mixed-effects models using lme4. *Journal of Statistical Software*, 67(1), 1-48. https://doi.org/10.18637/jss.v067.i01  
    Primary methods paper for the recommended `lme4` workflow.

13. R Foundation. `lme4` package documentation: https://cran.r-project.org/package=lme4  
    Official function and model-syntax documentation.

14. R Foundation. `nlme` package documentation: https://cran.r-project.org/package=nlme  
    Official documentation for linear/nonlinear mixed models and variance/correlation structures.

15. R Foundation. `emmeans` package documentation: https://cran.r-project.org/package=emmeans  
    Official documentation for estimated marginal means, contrasts, response-scale back-transformation, and multiplicity adjustment.

16. R Foundation. `glmmTMB` package documentation: https://cran.r-project.org/package=glmmTMB  
    Official documentation for mixed models with count, proportion, zero-inflation, and dispersion structures.

17. R Foundation. `DHARMa` vignette: https://cran.r-project.org/web/packages/DHARMa/vignettes/DHARMa.html  
    Official simulation-based residual diagnostics for hierarchical and generalized mixed models.

18. R Foundation. `agricolae` package documentation: https://cran.r-project.org/package=agricolae  
    Official documentation for randomization and common agricultural experimental designs.

19. SAS Institute. PROC GLIMMIX documentation: https://documentation.sas.com/doc/en/statug/15.3/statug_glimmix_details16.htm  
    Official SAS documentation for generalized linear mixed models.

20. IBM. SPSS MIXED command documentation: https://www.ibm.com/docs/en/spss-statistics/cd?topic=mixed-overview-command  
    Official SPSS documentation for linear mixed models.

## Data processing and reproducible reporting

21. Wickham, H., Çetinkaya-Rundel, M., & Grolemund, G. *R for Data Science*, 2nd ed. https://r4ds.hadley.nz/  
    Official book website for importing, tidying, transforming, and communicating data in R.

22. Tidyverse documentation: https://tidyverse.org/  
    Official ecosystem documentation for `readxl`, `dplyr`, `tidyr`, and related tools.

23. Quarto documentation: https://quarto.org/docs/guide/  
    Official reproducible report workflow for combining text, code, tables, and figures.

## Publication graphics

24. Wickham, H., Çetinkaya-Rundel, M., & Grolemund, G. *ggplot2: Elegant Graphics for Data Analysis*, 3rd ed. https://ggplot2-book.org/  
    Official book for the grammar of graphics and `ggplot2`.

25. ggplot2 reference documentation: https://ggplot2.tidyverse.org/  
    Official function-level documentation.

26. `patchwork` documentation: https://patchwork.data-imaginist.com/  
    Official documentation for composing multi-panel figures.

27. `scico` package: https://cran.r-project.org/package=scico  
    Scientific colour maps based on the work of Crameri et al.

28. Crameri, F., Shephard, G. E., & Heron, P. J. (2020). The misuse of colour in science communication. *Nature Communications*, 11, 5444. https://doi.org/10.1038/s41467-020-19160-7

29. Weissgerber, T. L., Milic, N. M., Winham, S. J., & Garovic, V. D. (2015). Beyond bar and line graphs: time for a new data presentation paradigm. *PLoS Biology*, 13(4), e1002128. https://doi.org/10.1371/journal.pbio.1002128

30. Rougier, N. P., Droettboom, M., & Bourne, P. E. (2014). Ten simple rules for better figures. *PLoS Computational Biology*, 10(9), e1003833. https://doi.org/10.1371/journal.pcbi.1003833

31. SAMPL statistical reporting guideline: https://www.equator-network.org/reporting-guidelines/sampl/  
    Use to structure transparent reporting of models, diagnostics, transformations, and uncertainty.

## Current Chinese standards and standards status

32. BBCH growth-stage monograph, Julius Kühn-Institut: https://www.julius-kuehn.de/media/Veroeffentlichungen/bbch%20epaper%20en/page.pdf  
    Use a BBCH code in addition to descriptive stage labels.

33. NY/T 2419-2013, 植株全氮含量测定 自动定氮仪法: https://std.samr.gov.cn/hb/search/stdHBDetailed?id=AF92C3A6433CA5BCE05397BE0A0AEB36

34. NY/T 2420-2013, 植株全钾含量测定 火焰光度计法: https://std.samr.gov.cn/hb/search/stdHBDetailed?id=AF92C3A6433DA5BCE05397BE0A0AEB36

35. NY/T 2421-2013, 植株全磷含量测定 钼锑抗比色法: https://std.samr.gov.cn/hb/search/stdHBDetailed?id=AF92C3A6433EA5BCE05397BE0A0AEB36

36. NY/T 2911-2025, 测土配方施肥技术规程: https://std.samr.gov.cn/hb/search/stdHBDetailed?id=350FE9C4CFC390D2E06397BE0A0A963B

37. GB/T 5519-2018, 谷物与豆类 千粒重的测定: https://std.samr.gov.cn/gb/search/gbDetailed?id=WgwRndaHyHQ%3D&mode=p

38. 农业农村部公告第977号, 2025-12-09: https://www.moa.gov.cn/nybgb/2026/202601/202601/t20260120_6480840.htm  
    This announcement repeals 297 standards, including NY/T 2017-2011 with a six-month transition. Do not describe NY/T 2017-2011 as current after the transition period.

## Scope limits

- A single-site, single-year trial supports conclusions for that trial and explicitly sampled conditions, not broad regional recommendations.
- A theoretical yield decomposition does not replace harvested yield.
- Correlations, PCA, or heatmaps do not establish causal treatment effects.
- Nutrient recovery based on mature stem, pod-shell, and seed excludes fallen leaves and must be named accordingly.
- Internal nutrient efficiency and partial factor productivity do not require the same control as AE and apparent RE; report the exact formula used.
