# Who did what

Records each member's contribution.

| Week | Members |
|------|---------|
| 2 | Adel and Andrew |
| 3 | Adel and Andrew |
| 4 | Huda and Tayyib |
| 5 | Tayyib |
| 6 | Huda |

Correction (4 December 2026): weeks 5 and 6 previously listed Nas. He was assigned to both weeks but did not contribute, so he has been removed from those rows.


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

### Further Work

- Conduct a sensitivity check for comparatively influential observations.
- Review and finalise the Question 1 section of the group report with the other members.


## Question 3: Seasonal Playing Time and Report Template

**Group member:** Andrew

**Date:** 4 December 2026

**Contribution:**
- Completed the Question 3 analysis: exploratory analysis, step by step model selection with F tests, lack of fit test, diagnostics, and sensitivity checks for the 3,960 minute ceiling and for clustering by club.
- Wrote `code/q3_minutes.R`, which reproduces every Question 3 number and Figure 3.
- Wrote Section 4 of the group report, the playing time finding in the executive summary, the data and choice of questions section and the limitations paragraph.
- Set up the group report in LaTeX (`reports/group_report.tex` and `.pdf`) around the brief's structure and the Week 11 marking criteria, with sized placeholders and guidance for each member's section.
- Recorded the Question 3 decisions and the report format in `notes/decision-notes.md`.
- Used AI assistance (Claude) to draft the code and text and to cross check the numbers, as permitted under the module's Green AI rating.
