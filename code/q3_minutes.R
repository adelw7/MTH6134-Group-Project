# MTH6134 Statistical Modelling II, Group L
# Analysis 3: Which player characteristics are associated with the total
# minutes a player played over the 2023/24 season?
#
# How to run: open the project at the repository root (or setwd() there)
# and run source("code/q3_minutes.R"). Paths are relative to the root.
# Reads:  league_players.csv
# Writes: outputs/model_results/q3_results.txt
#         outputs/graphs/q3_figure.pdf   (Figure 3 in the group report)
#
# Packages: lme4 for the club random intercept check
#           and survival for the censored regression check
#           (install.packages(c("lme4", "survival")) once if needed).
#
# Every number in Section 4 of the report is printed by this script; the
# comment beside each line gives the value quoted in the report.

library(lme4)
library(survival)

dir.create("outputs/graphs", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/model_results", recursive = TRUE, showWarnings = FALSE)


#### 1. Data ####

players <- read.csv("league_players.csv")

# Defenders are the reference position (largest group, 216 players)
players$position <- factor(players$position,
                           levels = c("DEF", "FWD", "GK", "MID"))
players$team <- factor(players$team)

nrow(players)                          # 620 players, 24 clubs
colSums(is.na(players))                # no missing values
summary(players$minutes_played)        # 105 to 3960, mean 2540
sd(players$minutes_played)             # 710

# Minutes have an upper limit in these data
max_minutes <- max(players$minutes_played)
at_max <- players$minutes_played == max_minutes
sum(at_max)                            # 16 players on exactly 3960 minutes
table(players$position[at_max])        # 12 of them goalkeepers


#### 2. Exploratory analysis ####

aggregate(minutes_played ~ position, data = players, FUN = mean)
# GK 3335, DEF 2711, MID 2407, FWD 2108
table(players$position)                # 62 GK, 216 DEF, 206 MID, 136 FWD
tapply(players$minutes_played, players$position, sd)   # 541 to 657

aggregate(minutes_played ~ training_load, data = players, FUN = mean)
# rises from 2109 (load 1) to 2802 (load 5)

# Position and training load together: mean minutes in each group
round(tapply(players$minutes_played,
             list(players$position, players$training_load), mean))
table(players$position, players$training_load)   # load 1 groups are small

round(cor(players[, c("minutes_played", "training_load", "age",
                      "bmi", "prev_injuries")])[, 1], 3)
# training load 0.21, age, BMI and previous injuries all below 0.03

# Average training load hardly differs by position, so the position and
# training load associations can be told apart
round(tapply(players$training_load, players$position, mean), 1)   # 3.1 to 3.4

# Our week 2 model: age alone explains almost nothing
m_age <- lm(minutes_played ~ age, data = players)
summary(m_age)$r.squared               # 0.0003


#### 3. Model selection: backward elimination with F tests ####
# Normal linear model (Gaussian GLM, identity link). Injury status is not
# a candidate predictor: injury in the same season can both reduce and
# result from playing time.
#
# Rule: start from all five characteristics plus the position by training
# load interaction. Test the interaction first, then remove main effects
# one at a time, largest p-value first, while p > 0.05. Each F test has
# H0: the coefficients of the removed term are all zero. F tests decide.

m0 <- lm(minutes_played ~ position * training_load + age + bmi +
           prev_injuries, data = players)
anova(update(m0, . ~ . - position:training_load), m0)
# step 1, interaction: F(3, 609) = 1.75, p = 0.156, remove

m1 <- update(m0, . ~ . - position:training_load)
drop1(m1, test = "F")
# step 2, age has the largest p: F(1, 612) = 0.05, p = 0.815, remove

m2 <- update(m1, . ~ . - age)
drop1(m2, test = "F")
# step 3, BMI: F(1, 613) = 0.10, p = 0.749, remove

m3 <- update(m2, . ~ . - bmi)
drop1(m3, test = "F")
# step 4, previous injuries: F(1, 614) = 0.39, p = 0.535, remove

m_sel <- update(m3, . ~ . - prev_injuries)
drop1(m_sel, test = "F")
# step 5, position F(3, 615) = 66.87 and training load F(1, 615) = 34.99,
# both p < 0.001, keep both. Selected model: position + training load.

# AIC as a second check on the F tests (lower is better)
AIC(m0, m_sel)             # starting model 9713.9, selected model 9707.8

# Did we miss anything? Add each other pairwise interaction and each squared
# term, one at a time, to the model with all five main effects (m1)
extra_terms <- c("position:age", "position:bmi", "position:prev_injuries",
                 "training_load:age", "training_load:bmi",
                 "training_load:prev_injuries", "age:bmi",
                 "age:prev_injuries", "bmi:prev_injuries",
                 "I(training_load^2)", "I(age^2)", "I(bmi^2)",
                 "I(prev_injuries^2)")
extra_p <- sapply(extra_terms, function(term) {
  bigger <- update(m1, as.formula(paste(". ~ . +", term)))
  anova(m1, bigger)$`Pr(>F)`[2]
})
round(extra_p, 3)          # smallest is 0.098 (age by BMI), none needed

# Is one linear trend in training load adequate?
m_tlf <- lm(minutes_played ~ position + factor(training_load),
            data = players)
anova(m_sel, m_tlf)        # F(3, 612) = 0.40, p = 0.750, yes


#### 4. Goodness of fit ####

# Lack of fit F test: selected model against a separate mean for each of
# the 20 position by training load groups (all groups have players)
m_cells <- lm(minutes_played ~ position * factor(training_load),
              data = players)
anova(m_sel, m_cells)      # F(15, 600) = 0.60, p = 0.874, no lack of fit

summary(m_sel)             # R^2 0.280, residual SE 604 minutes
sigma(m_sel) / 90          # residual SD is about 6.7 full matches

# Equal variance across positions: residual SD in each position, and the
# Brown-Forsythe test (ANOVA on absolute deviations from each position's
# median residual). H0: the residual variance is the same in every position
res <- residuals(m_sel)
round(tapply(res, players$position, sd))   # 522 (GK) to 643 (MID)
abs_dev <- abs(res - ave(res, players$position, FUN = median))
anova(lm(abs_dev ~ players$position))      # F(3, 616) = 2.33, p = 0.073


#### 5. Estimates and interpretation ####

estimates <- round(cbind(estimate = coef(m_sel), confint(m_sel)), 1)
estimates                  # quoted with their CIs in the report
# training load +143.5 (95.9 to 191.2) minutes per point
# GK +578.5 (406.8 to 750.2), MID -321.6 (-437.3 to -205.8),
# FWD -621.7 (-751.8 to -491.7), all relative to defenders

coef(m_sel)["training_load"] / 90      # 1.6 full matches per point
4 * coef(m_sel)["training_load"]       # 574 minutes from load 1 to load 5

# Fitted minutes for each position at training load 1, 3 and 5
new_players <- expand.grid(position = levels(players$position),
                           training_load = c(1, 3, 5))
new_players$fitted <- round(predict(m_sel, newdata = new_players))
new_players                # forward on load 1: 1788, goalkeeper on 5: 3562

# The same two expected values with 95% confidence intervals
expected_ci <- round(predict(m_sel, interval = "confidence",
                             newdata = data.frame(position = c("FWD", "GK"),
                                                  training_load = c(1, 5))))
expected_ci
# forward on load 1: 1788 (1641 to 1935), goalkeeper on 5: 3562 (3394 to 3731)

# For one goalkeeper the 95% prediction interval passes the 3960 maximum
# at every training load, where the normal model fits least well
gk_pred <- round(predict(m_sel, interval = "prediction",
                         newdata = data.frame(position = "GK",
                                              training_load = 1:5)))
gk_pred

# One player: a defender on training load 3
def_pred <- round(predict(m_sel, interval = "prediction",
                          newdata = data.frame(position = "DEF",
                                               training_load = 3)))
def_pred                   # 2697, 95% interval 1507 to 3886

# Players injured this season did not play fewer minutes
aggregate(minutes_played ~ injured, data = players, FUN = mean)  # 2526, 2605
t.test(minutes_played ~ injured, data = players, var.equal = TRUE)  # p = 0.28
# R gives not injured minus injured: -79 (-223 to 65), so injured players
# played 79 more minutes on average (95% CI -65 to 223)


#### 6. Diagnostics ####

std_res <- rstandard(m_sel)
cooks   <- cooks.distance(m_sel)

max(abs(std_res))          # 2.86, no standardised residual beyond 3
max(cooks)                 # 0.028, no influential players
players[order(cooks, decreasing = TRUE)[1:3],
        c("team", "position", "minutes_played", "training_load")]
tapply(residuals(m_sel), players$position, sd)   # smallest for goalkeepers


#### 7. Sensitivity: the 3960 minute ceiling ####

# (a) Refit without the 16 players on the maximum
m_below <- lm(minutes_played ~ position + training_load,
              data = players[!at_max, ])
round(cbind(estimate = coef(m_below), confint(m_below)), 1)
# training load +140.6 (93.2 to 188.0), GK +452.2 (267.9 to 636.4)

# (b) Censored (Tobit) regression: treats 3960 as an upper limit, so a
#     player on 3960 minutes counts as "at least 3960"
m_tobit <- survreg(Surv(minutes_played, minutes_played < max_minutes) ~
                     position + training_load,
                   data = players, dist = "gaussian")
tobit_ci <- round(cbind(estimate = coef(m_tobit), confint(m_tobit)), 1)
tobit_ci
# training load +145.7 (97.2 to 194.1), GK +640.6 (463.3 to 817.8)


#### 8. Sensitivity: players are grouped within 24 clubs ####

m_club <- lmer(minutes_played ~ position + training_load + (1 | team),
               data = players)
summary(m_club)            # club SD about 86, residual SD about 599
round(cbind(lm = coef(m_sel), lmer = fixef(m_club)), 1)
# every position and training load estimate moves by less than 3 minutes
club_var <- as.data.frame(VarCorr(m_club))$vcov
club_share <- round(club_var[1] / sum(club_var), 3)
club_share                 # 0.020: clubs explain about 2%

# LR test of the club variance (both models fitted by maximum likelihood).
# The variance cannot be negative, so the p-value is half the usual one
m_club_ml <- update(m_club, REML = FALSE)
lr_club <- as.numeric(2 * (logLik(m_club_ml) - logLik(m_sel)))
club_test <- c(LR = round(lr_club, 2),
               p = round(0.5 * pchisq(lr_club, 1, lower.tail = FALSE), 3))
club_test                  # LR 1.79, p = 0.091


#### 9. Save results ####

capture.output(
  anova(update(m0, . ~ . - position:training_load), m0),
  drop1(m1, test = "F"), drop1(m2, test = "F"), drop1(m3, test = "F"),
  drop1(m_sel, test = "F"), AIC(m0, m_sel), round(extra_p, 3),
  anova(m_sel, m_tlf), anova(m_sel, m_cells),
  summary(m_sel), estimates, new_players, expected_ci, gk_pred, def_pred,
  t.test(minutes_played ~ injured, data = players, var.equal = TRUE),
  max(abs(std_res)), max(cooks),
  round(tapply(res, players$position, sd)),
  anova(lm(abs_dev ~ players$position)),
  round(cbind(estimate = coef(m_below), confint(m_below)), 1),
  tobit_ci,
  summary(m_club), club_share, club_test,
  file = "outputs/model_results/q3_results.txt"
)


#### 10. Figure 3 for the report ####

pos_cols  <- c(DEF = "#1F77B4", FWD = "#D62728", GK = "#2CA02C",
               MID = "#FF7F0E")
pos_names <- c(DEF = "Defender", FWD = "Forward", GK = "Goalkeeper",
               MID = "Midfielder")
cell_means <- aggregate(minutes_played ~ position + training_load,
                        data = players, FUN = mean)

pdf("outputs/graphs/q3_figure.pdf", width = 8.2, height = 2.55)
par(mfrow = c(1, 3), mar = c(3.6, 4, 1.8, 0.6), mgp = c(2.4, 0.6, 0),
    tcl = -0.25, cex = 0.92)

# (a) observed mean minutes in each position and training load group,
#     with the fitted parallel lines from the selected model
plot(NA, xlim = c(1, 8), ylim = c(1400, 3800), xaxt = "n",
     xlab = "Training load", ylab = "Minutes played",
     main = "(a) Means and model")
axis(1, at = 1:5)
for (p in levels(players$position)) {
  sub <- cell_means[cell_means$position == p, ]
  points(sub$training_load, sub$minutes_played, pch = 19, col = pos_cols[p])
  fitted_line <- predict(m_sel, newdata = data.frame(position = p,
                                                     training_load = 1:5))
  lines(1:5, fitted_line, col = pos_cols[p], lwd = 2)
  text(5, fitted_line[5], pos_names[p], pos = 4, col = pos_cols[p],
       cex = 0.85)   # label each line at its right end
}

# (b) standardised residuals against fitted values;
#     red triangles are the 16 players on 3960 minutes
plot(fitted(m_sel), std_res,
     pch = ifelse(at_max, 17, 1),
     col = ifelse(at_max, "#D62728", "grey40"),
     xlab = "Fitted minutes", ylab = "Standardised residual",
     main = "(b) Residuals")
abline(h = 0, lty = 2)

# (c) normal Q-Q plot of the standardised residuals
qqnorm(std_res, pch = 1, col = "grey40", main = "(c) Normal Q-Q",
       xlab = "Theoretical quantiles", ylab = "Standardised residual")
qqline(std_res, lty = 2)

dev.off()
