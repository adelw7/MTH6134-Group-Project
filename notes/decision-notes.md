# MTH6134 Statistical Modelling II
## Group Project - Decision Notes

### Initial Project Setup

**Dataset:** Midland Premier League 2023/24

We have been provided with two datasets:

1. league_players.csv - Information about 620 players.
2. ashford_matches.csv - Information about 46 matches.

### Planned Exploratory Data Analysis

We plan to:
- Import both datasets into R.
- Examine the structure of the variables.
- Calculate summary statistics.
- Check for missing values.
- Produce exploratory graphs.

### Initial Statistical Model

We plan to investigate whether player age is
associated with injury status using logistic regression.

We selected logistic regression because the response
variable, injured, is binary (0 or 1).

### Further Work

We will evaluate the initial model and investigate
additional statistical models as the module progresses.

Our final analyses will be selected after reviewing
the full project brief.


### Week 2 — Completed Analysis

**Research question:** Is player age associated with total minutes played during the season?

We explored both datasets using summary statistics and graphical methods. We also fitted a simple normal linear regression model with minutes played as the response variable and age as the explanatory variable.

The fitted regression equation was:

Predicted minutes played = 2616.048 − 3.023 × Age

The coefficient for age was −3.023 (SE = 7.384, p = 0.682). Therefore, there was insufficient evidence of a linear association between age and minutes played at the 5% significance level.

The model had an R-squared value of 0.0002712, meaning that age explained approximately 0.027% of the observed variation in minutes played.

Residual diagnostics suggested some departures from normality in the tails and identified potentially unusual observations.

**Decision:** Retain the model as an initial exploratory example, while acknowledging its limited explanatory power.


### Week 3: model-planning draft for group review

Retain `notes/week03-glm-planning.md` as the single Week 3 planning note. It proposes Bernoulli/logit for injury, Poisson/log for goals, and Gaussian/identity for minutes played. The note now states the conditional assumptions and the limitations of ordinal predictors, season-total minutes and grouped observations. No additional model has been fitted as part of these edits.



## Question 1 — Player Injury Risk Analysis

**Date:** 20 November 2026

### Research Question

Which player characteristics are associated with the probability of injury during the 2023/24 Midland Premier League season?

### Dataset and Exploratory Analysis

We used `league_players.csv`, containing observations for 620 players from 24 clubs.

The response variable was `injured`, which takes the value 1 if a player was injured during the season and 0 otherwise.

Of the 620 players, 115 (18.5%) were injured.

Exploratory analysis showed differences in observed injury rates across playing positions:

- Defenders: 15.74%
- Forwards: 18.38%
- Goalkeepers: 27.42%
- Midfielders: 18.93%

### Model Choice

We selected binomial logistic regression because the response variable is binary.

The initial full model included age, training load, previous injuries, BMI and playing position.

This allowed us to investigate the association between each characteristic and injury status while adjusting for the other predictors.

### Model Selection

We compared the full model against a reduced model containing only age, training load and previous injuries.

The likelihood ratio test produced:

- Test statistic: 3.0438
- Degrees of freedom: 4
- p-value: 0.5505

There was insufficient evidence that adding BMI and playing position improved model fit.

The reduced model also had a lower AIC (547.27) than the full model (552.23).

**Decision:** Select the reduced logistic regression model containing age, training load and previous injuries.

### Selected Model Results

In the reduced model:

- Age: OR = 1.111, 95% CI = (1.050, 1.176), p = 0.000292.
- Training load: OR = 1.377, 95% CI = (1.110, 1.709), p = 0.003705.
- Previous injuries: OR = 1.667, 95% CI = (1.395, 1.993), p < 0.001.

All three variables were positively associated with injury odds after adjustment for the other predictors.

### Model Diagnostics

The calibration plot showed reasonable agreement between observed and predicted injury proportions, although some deviations were present, particularly among players with higher predicted injury probabilities.

Cook's distances were generally low, although a few observations had comparatively higher influence.

The standardised deviance residuals formed two bands, as expected for individual binary observations. Several large positive residuals represented injured players with low fitted injury probabilities.

### Limitations and Further Checks

The analysis identifies associations rather than causal effects.

Players were grouped within 24 clubs, but this model did not explicitly account for possible within-club dependence.

A sensitivity check of the comparatively influential observations should be completed before the analysis is finalised.

The standard residual deviance chi-squared approximation is not considered a reliable standalone goodness-of-fit assessment for these ungrouped binary data.

### Files

- `code/question1_injuries.R`
- `outputs/model_results/q1_results.txt`
- `outputs/graphs/q1_injury_position.png`
- `outputs/graphs/q1_residuals.png`
- `outputs/graphs/q1_cooks.png`
- `outputs/graphs/q1_calibration.png`

### Question 1 — Influence Sensitivity Analysis

A sensitivity analysis was conducted to assess the influence of individual observations on the selected logistic regression model.

The five observations with the highest Cook's distances (238, 281, 546, 169 and 101) were temporarily excluded, and the reduced model was refitted.

The estimated odds ratios changed as follows:

| Predictor | Full dataset | Excluding five observations |
|---|---:|---:|
| Age | 1.111 | 1.139 |
| Training load | 1.377 | 1.522 |
| Previous injuries | 1.667 | 1.759 |

All three estimated associations remained positive, although the training-load estimate showed some sensitivity to the exclusions.

**Decision:** Retain the model fitted to all 620 observations, as the sensitivity analysis did not provide sufficient justification for permanently excluding these players. Acknowledge the influence of some observations as a limitation.

Retained the same reduced model after sequential likelihood ratio tests. The calibration test indicated some lack of fit (p = 0.027), while accounting for club-level clustering gave zero estimated variance and unchanged odds ratios.

### Question 1 — Revised interaction model (24 December 2026)

An AI-assisted check identified the age × training load interaction; Andrew flagged it and Adel ran and verified the revised model. This supersedes the additive model above.

| Step | Term tested | LR (df) | p | Decision |
|---|---|---:|---:|---|
| 1 | Age × previous injuries | 0.03 (1) | 0.864 | Remove |
| 2 | BMI | 0.07 (1) | 0.786 | Remove |
| 3 | Position | 2.76 (3) | 0.430 | Remove |
| 4 | Training load × previous injuries | 3.52 (1) | 0.061 | Remove |
| 5 | Age × training load | 13.97 (1) | 0.0002 | Keep |
| 5 | Previous injuries | 32.71 (1) | < 0.001 | Keep |

Age and load stay because their interaction stays. AIC fell from 547.27 to 535.30. At load 4, five more years of age is associated with 2.52 times the odds (95% CI 1.71–3.71), holding previous injuries fixed. The ten-group calibration test indicates misfit (p = 0.018); the lowest-risk group had 8 injuries versus 3.4 expected. The interaction remains after removing the five most influential players (p = 0.0009); estimated club variance is zero. Keep the model fitted to all 620 players.

## Question 3: Seasonal Playing Time

**Date:** 4 December 2026

### Research Question

Which player characteristics are associated with the total minutes a player played over the 2023/24 season?

### Exploratory Analysis

- Minutes played (620 players): mean 2,540, SD 710, range 105 to 3,960, roughly symmetric.
- 16 players recorded exactly 3,960 minutes, the maximum in the data. 12 of them are goalkeepers. This is a ceiling.
- Mean minutes by position: goalkeepers 3,335, defenders 2,711, midfielders 2,407, forwards 2,108. SD within position 541 to 657.
- Looking at position and training load together, mean minutes rise with training load at a similar rate in every position from load 2 upwards. The load 1 groups have only 2 to 7 players each.
- Age, BMI and previous injuries are almost uncorrelated with minutes (|r| < 0.03). This is why the Week 2 age only model explained 0.03% of the variation.

### Model Choice

Normal linear model (Gaussian GLM, identity link), because the response is continuous and roughly symmetric with similar spread in each position.

Y_i ~ N(mu_i, sigma^2), mu_i = b0 + b1 F_i + b2 G_i + b3 M_i + b4 T_i, with indicators for forward, goalkeeper and midfielder (defenders are the reference, as the largest group) and T_i the training load score.

Injury status was not used as a predictor: an injury during the same season can both reduce and result from playing time.

### Model Selection

Rule: start from all five characteristics plus the position by training load interaction. Test the interaction first, then remove main effects one at a time, largest p-value first, while p > 0.05. F tests decide (H0: the removed term's coefficients are zero).

| Step | Term tested | F (df) | p | Decision |
|---|---|---|---|---|
| 1 | Position x training load | 1.75 (3, 609) | 0.156 | Remove |
| 2 | Age | 0.05 (1, 612) | 0.815 | Remove |
| 3 | BMI | 0.10 (1, 613) | 0.749 | Remove |
| 4 | Previous injuries | 0.39 (1, 614) | 0.535 | Remove |
| 5 | Position | 66.87 (3, 615) | < 0.001 | Keep |
| 5 | Training load | 34.99 (1, 615) | < 0.001 | Keep |

Training load as a five level factor instead of a linear trend: F(3, 612) = 0.40, p = 0.750, so the linear trend is kept.

**Decision:** Select position + training load.

### Goodness of Fit and Diagnostics

- Lack of fit F test against a separate mean for each of the 20 position by training load groups: F(15, 600) = 0.60, p = 0.874. No evidence of lack of fit.
- R² 0.280, residual SD 604 minutes (about 6.7 full matches).
- Residuals against fitted values: no pattern, apart from a narrower spread at the highest fitted values where the 3,960 minute ceiling cuts off the goalkeepers' larger residuals.
- Normal Q-Q plot: points follow the line closely.
- Largest standardised residual 2.86 in size. Largest Cook's distance 0.028, so no influential players.

### Selected Model Results

| Comparison | Estimate (minutes) | 95% CI |
|---|---:|---|
| One extra point of training load | +143.5 | 95.9 to 191.2 |
| Goalkeeper against defender | +578.5 | 406.8 to 750.2 |
| Midfielder against defender | −321.6 | −437.3 to −205.8 |
| Forward against defender | −621.7 | −751.8 to −491.7 |

Fitted minutes: forward on load 1 about 1,788, goalkeeper on load 5 about 3,562. A defender on load 3 has fitted value 2,697 with a 95% prediction interval of 1,507 to 3,886.

Players injured this season did not play fewer minutes (means 2,605 against 2,526, t test p = 0.28). Possible explanation: more minutes means more exposure to injury. The data cannot confirm this.

### Sensitivity Checks

| Check | Training load | Goalkeeper vs defender |
|---|---:|---:|
| Selected model, all 620 players | +143.5 | +578.5 |
| Without the 16 players on 3,960 minutes | +140.6 (93.2 to 188.0) | +452.2 (267.9 to 636.4) |
| Censored (Tobit) regression, 3,960 as an upper limit | +145.7 | +640.6 |
| Random intercept for club (lmer) | +140.7 | +580.4 |

Club random intercept: between club SD about 86 minutes, within club SD about 599. No estimate moved by more than 3 minutes.

**Decision:** Keep the linear model fitted to all 620 players. Report the ceiling and the sensitivity results. The training load and position conclusions hold in every check. The size of the goalkeeper difference is the least stable estimate.

### Files

- `code/q3_minutes.R`
- `outputs/graphs/q3_figure.pdf` (Figure 3) and `outputs/model_results/q3_results.txt`, both written by the script
- Section 4 of `reports/group_report.tex`

### Checking

Confirmed on 7 December 2026 by running `code/q3_minutes.R` in R 4.4.2. Every number matched the earlier independent cross check except the censored (Tobit) check, where R gives +145.7 for training load and +640.6 for goalkeepers (the cross check had +144.6 and +639.9). The table above, the script comments and the report now use the R values. `outputs/model_results/q3_results.txt` and `outputs/graphs/q3_figure.pdf` are the R outputs.

### Checks Added on 27 and 29 December 2026

- Every other pairwise interaction and squared term, added one at a time to the model with all five characteristics: none needed (all p > 0.09).
- AIC agrees with the F tests: 9,707.8 for the selected model against 9,713.9 for the starting model.
- Residual spread is similar in every position: SD 522 to 643 minutes, Brown-Forsythe test F(3, 616) = 2.33, p = 0.073.
- For a goalkeeper, the 95% prediction interval passes the 3,960 minute maximum at every training load. The report gives this as a limitation.
- Clubs explain about 2% of the variation: SD 86 minutes between clubs and 599 within, likelihood ratio 1.79, p = 0.091.
- Players injured this season played 79 more minutes on average (95% CI -65 to 223).

None of these checks changes the selected model.

**Report changes:** The estimates table was removed and its numbers moved into the text. Section 4 was shortened to help the report fit four pages, so the Brown-Forsythe and club likelihood ratio results are recorded here and in the script instead. Figure 3 was redrawn with larger text and panels labelled (a) to (c).

`code/q3_minutes.R` was run again on 29 December 2026 in R 4.3.3. It gave no errors and every earlier number was unchanged.


## Group Report Format

**Date:** 4 December 2026

The group report is written in LaTeX (`reports/group_report.tex`, compiled on Overleaf), matching the layout of the module's own documents and the Week 11 example reports. It can be edited together on Overleaf.

- Structure follows the brief: executive summary (three findings, at most half a page), data and choice of questions, one section per analysis (exploration, model written out in full, step by step selection and goodness of fit, results with 95% CIs, robustness), conclusions and limitations, then the R code appendix with the workspace link.
- 11pt, 2cm margins, four narrative pages. Each analysis has one three panel figure (exploration, residuals, Q-Q or calibration) and one selection table, to fit three analyses in four pages.
- The appendix reads the scripts straight from `code/`, so it always shows the code that produced the numbers.
- Placeholder text for Analyses 1 and 2 is sized to the space available. Detailed guidance for each part, from the brief, the writing tips and the Week 11 marking workshop, is in comments in the `.tex` file.
- Findings are stated once, in the executive summary and conclusions, not repeated at the end of each analysis.

### Q1 — Additional checks, 29 December 2026

- The positive training-load association has a pointwise 95% CI above 1 at ages 26–36 (at age 26: OR 1.39, 95% CI 1.11 to 1.74). At ages 22 and 25 the interval includes 1; the youngest ages 17–18 have an interval below 1, so it is the positive association in older players that we emphasise.
- Keeping the load × previous-injuries interaction gives a slightly lower AIC (533.8 against 535.3). With it, the OR per load point at age 30 and no previous injuries is 1.79 (95% CI 1.20 to 2.65); the conclusion holds. We retained the simpler model using the pre-specified likelihood-ratio test (p = 0.061).
- Adding seven other pairwise interactions with their main effects did not reduce AIC by one point or more (best: age × BMI, reduction of 0.51). This is an exploratory sensitivity check, not seven independent confirmatory tests.
- Calibration is imperfect, particularly in the lowest fitted-risk group (8 injured, 3.4 expected; ten-group Hosmer–Lemeshow p = 0.018). Very low fitted risks should not be treated as reliable. The supplementary residual plot shows the two expected binary-outcome bands.
- At age 30 with two previous injuries, fitted risk is 16.9% (9.9 to 27.5%) at load 2 and 48.9% (38.9 to 59.0%) at load 4.

These checks and results are from the revised Q1 script and 29 December output. The principal estimates, sensitivity model and calibration were independently cross-checked against the group dataset with AI assistance. Adel's own final R run and review are still to be confirmed.
