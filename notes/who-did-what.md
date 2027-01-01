# Who did what

Records each member's contribution.

| Week | Members |
|------|---------|
| 2 | Adel and Andrew |
| 3 | Adel and Andrew |
| 4 | Huda and Tayyib |
| 5 | Tayyib and Naz|
| 6 | Huda and Naz|
| 8 | Naz |
| 9 | Naz |



### Week 2 — Data Exploration and Linear Regression

**Group member:** Adel and Andrew

**Contribution:**
- Imported the player and match datasets into R.
- Produced descriptive statistics and exploratory plots.
- Fitted a simple normal linear regression model investigating age and minutes played.
- Examined model diagnostics.
- Interpreted the regression results.


## Question 1 — Player Injury Risk Analysis

**Group member:** Adel

**Contribution:** Statistical modelling, exploratory analysis, model comparison and diagnostics.

### Work Completed

- Investigated the research question concerning player characteristics associated with injury status.
- Used the `league_players.csv` dataset containing 620 observations.
- Conducted exploratory analysis of injury rates by playing position.
- Fitted a binomial logistic regression model using age, training load, previous injuries, BMI and playing position.
- Fitted a reduced logistic regression model using age, training load and previous injuries.
- Compared the two models using a likelihood ratio test and Akaike Information Criterion (AIC).
- Calculated and interpreted odds ratios and 95% confidence intervals.
- Generated and reviewed calibration, residual and Cook's distance diagnostic plots.
- Contributed to the statistical interpretation and documentation of Question 1.
- Prepared the R script and associated outputs for the shared repository.
- Completed the sensitivity analysis, sequential model selection, calibration test and club-level robustness check with AI assistance. Ran the revised R script and verified the results.
- Reviewed the age-by-training-load interaction flagged by Andrew following an AI-assisted check, ran the revised R script, verified the results and updated the report and outputs with AI assistance.

## Question 2 — Goals Scored by Ashford United

**Group members:** Huda, Naz and Tayyib

**Contribution:** Statistical modelling, exploratory analysis, diagnostics, sensitivity analysis and report writing.

### Work Completed

**Huda:**

- Developed an independent R script with AI assistance to cross-check the Question 2 analysis.
- Conducted exploratory analysis, model selection, diagnostics and sensitivity analysis.
- Produced five graphs and shared the sensitivity graph and its code for the appendix.
- Ran the script and confirmed that the main results matched Tayyib's analysis.

**Tayyib:**

- Developed the final R script used in the group report and Overleaf appendix.

**Naz and Tayyib:**

- Completed the final written section for Question 2.
- Justified the model selection and interpreted the statistical results.
- Discussed the model diagnostics, sensitivity analysis and limitations.
- Presented the findings in the context of Ashford United's performance.
## Question 3: Seasonal Playing Time and Report Template

**Group member:** Andrew

**Date:** 4 December 2026

**Contribution:**
- Completed the Question 3 analysis: exploratory analysis, step by step model selection with F tests, lack of fit test, diagnostics, and sensitivity checks for the 3,960 minute ceiling and for clustering by club.
- Wrote `code/q3_minutes.R`, which reproduces every Question 3 number and Figure 3.
- Wrote Section 4 of the group report, the playing time finding in the executive summary, the data and choice of questions section and the limitations paragraph.
- Set up the group report in LaTeX (`reports/group_report.tex` and `.pdf`) around the brief's structure and the Week 11 marking criteria, with sized placeholders and guidance for each member's section.
- Recorded the Question 3 decisions and the report format in `notes/decision-notes.md`.

**Revisions (Andrew, 27 December 2026):**
- Added 95% confidence intervals to every Section 4 estimate that was missing one.
- Corrected the goalkeeper difference to 578 minutes (578.47, previously given as 579).
- Tested the other pairwise interactions and squared terms. None were needed.
- Added checks on equal variance, the goalkeeper prediction intervals and the club variance.
- Removed the estimates table and moved its numbers into the text to save space.
