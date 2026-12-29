# MTH6134 Group L -- Question 1: Player injury risk
# Original analysis: Adel. Additional checks and drafting: AI-assisted;
# review and acknowledge in the final group submission.
# Run from the repository root: source("code/question1_injuries.R", echo = TRUE)
players <- read.csv("league_players.csv")
players$position <- factor(players$position)
players$team <- factor(players$team)
stopifnot(nrow(players) == 620, !anyNA(players), all(players$injured %in% 0:1))
dir.create("outputs/graphs", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/model_results", recursive = TRUE, showWarnings = FALSE)

# Exploratory summaries
position_table <- table(players$position, players$injured)
position_test <- chisq.test(position_table)
prev_summary <- aggregate(injured ~ prev_injuries, players,
                          function(z) c(n = length(z), proportion = mean(z)))
players$age_band <- cut(players$age, breaks = c(16, 22, 27, 36),
                        labels = c("17-22", "23-27", "28-36"))
players$load_group <- cut(players$training_load, breaks = c(0, 2, 3, 5),
                          labels = c("1-2", "3", "4-5"))
count <- xtabs(~ load_group + age_band, players)
injured_count <- xtabs(injured ~ load_group + age_band, players)
rate <- injured_count / count

# Centre age at 25 and load at 3, so main effects refer to a typical player.
players$age_c <- players$age - 25
players$load_c <- players$training_load - 3

# Selection: likelihood ratio tests, one term at a time, largest p-value first.
# Start from all five characteristics and the pairwise interactions between
# age, load and previous injuries. Main effects stay while in an interaction.
m1 <- glm(injured ~ (age_c + load_c + prev_injuries)^2 + bmi + position,
          family = binomial(), data = players)
m2 <- update(m1, . ~ . - age_c:prev_injuries)
m3 <- update(m2, . ~ . - bmi)
m4 <- update(m3, . ~ . - position)
model_final <- update(m4, . ~ . - load_c:prev_injuries)
steps <- lapply(list(m1, m2, m3, m4, model_final), drop1, test = "Chisq")
model_additive <- update(model_final, . ~ . - age_c:load_c)
additive_vs_final <- c(AIC_additive = AIC(model_additive), AIC_final = AIC(model_final))

# Linearity: add a curved term for each characteristic in turn
curved <- add1(model_final, . ~ . + I(age_c^2) + I(load_c^2) + I(prev_injuries^2),
               test = "Chisq")

# Odds ratios with Wald 95% intervals, for any combination of coefficients
or_ci <- function(k, model = model_final) {
  est <- sum(k * coef(model)); se <- sqrt(drop(t(k) %*% vcov(model) %*% k))
  exp(c(OR = est, low = est - 1.96 * se, high = est + 1.96 * se))
}
# coefficient order: intercept, age_c, load_c, prev_injuries, age_c:load_c
ages <- c(22, 25, 30)
load_or <- t(sapply(ages, function(a) or_ci(c(0, 0, 1, 0, a - 25))))
rownames(load_or) <- paste("one load point, age", ages)
age5_or <- t(sapply(1:5, function(l) or_ci(c(0, 5, 0, 0, 5 * (l - 3)))))
rownames(age5_or) <- paste("five years of age, load", 1:5)
prev_or <- or_ci(c(0, 0, 0, 1, 0))

# Extra numbers quoted in the report: the age at which the load interval first
# excludes 1, the model that keeps load by previous injuries, the change in AIC
# from every other pairwise interaction, and a player with two past injuries.
load_or_by_age <- t(sapply(17:36, function(a) or_ci(c(0, 0, 1, 0, a - 25))))
rownames(load_or_by_age) <- 17:36          # interval is above 1 from age 26

keep_load_prev <- c(AIC_final = AIC(model_final), AIC_with_load_prev = AIC(m4))
load_or_30_m4 <- or_ci(c(0, 0, 1, 0, 5, 0), m4)   # age 30, no previous injuries

other <- c("age_c*bmi", "age_c*position", "load_c*bmi", "load_c*position",
           "prev_injuries*bmi", "prev_injuries*position", "bmi*position")
other_aic <- sapply(other, function(x)
  AIC(update(model_final, as.formula(paste(". ~ . +", x)))) - AIC(model_final))

two_prev <- data.frame(age_c = 5, load_c = c(-1, 1), prev_injuries = 2)
lp2 <- predict(model_final, two_prev, se.fit = TRUE)
two_prev_ci <- plogis(cbind(p = lp2$fit, low = lp2$fit - 1.96 * lp2$se.fit,
                            high = lp2$fit + 1.96 * lp2$se.fit))

# Fitted probabilities with 95% intervals (built on the log odds scale)
profiles <- expand.grid(age = c(22, 30), training_load = c(2, 4), prev_injuries = 0)
profiles <- rbind(profiles, data.frame(age = 30, training_load = 4, prev_injuries = 2))
lp <- predict(model_final, transform(profiles, age_c = age - 25, load_c = training_load - 3),
              se.fit = TRUE)
profiles$p <- plogis(lp$fit)
profiles$low <- plogis(lp$fit - 1.96 * lp$se.fit)
profiles$high <- plogis(lp$fit + 1.96 * lp$se.fit)

# Hosmer-Lemeshow: group into ten equally sized groups, breaking ties
# by original row order. Ungrouped binary deviance/df is not a fit test.
p_hat <- fitted(model_final)
g <- ceiling(rank(p_hat, ties.method = "first") / length(p_hat) * 10)
ng <- as.numeric(table(g))
observed <- as.numeric(tapply(players$injured, g, sum))
expected <- as.numeric(tapply(p_hat, g, sum))
HL <- sum((observed - expected)^2 / (expected * (1 - expected / ng)))
HL_p <- pchisq(HL, df = length(ng) - 2, lower.tail = FALSE)
calibration <- data.frame(group = seq_along(ng), n = ng,
                          observed = observed, expected = expected)

# Does the result depend on the number of groups?
hl_test <- function(k) {
  gk <- ceiling(rank(p_hat, ties.method = "first") / length(p_hat) * k)
  n <- tapply(p_hat, gk, length); o <- tapply(players$injured, gk, sum)
  e <- tapply(p_hat, gk, sum); h <- sum((o - e)^2 / (e * (1 - e / n)))
  c(groups = k, HL = h, p = pchisq(h, k - 2, lower.tail = FALSE))
}
HL_by_groups <- t(sapply(5:15, hl_test))

# Influence: refit after removing the five largest Cook's distances.
cooks <- cooks.distance(model_final)
top5 <- order(cooks, decreasing = TRUE)[1:5]
model_sensitivity <- update(model_final, data = players[-top5, ])
comparison <- rbind(
  load_30_full = or_ci(c(0, 0, 1, 0, 5)),
  load_30_without = or_ci(c(0, 0, 1, 0, 5), model_sensitivity),
  prev_full = prev_or,
  prev_without = or_ci(c(0, 0, 0, 1, 0), model_sensitivity))
interaction_without <- drop1(model_sensitivity, test = "Chisq")

# Within-club dependence: random-intercept logistic model.
# The near-zero variance is a boundary estimate, not proof of independence.
if (!requireNamespace("lme4", quietly = TRUE)) {
  stop("Install lme4 before running: install.packages('lme4')")
}
mixed <- lme4::glmer(injured ~ age_c * load_c + prev_injuries + (1 | team),
                      family = binomial(), data = players, nAGQ = 15)
club_var <- as.numeric(lme4::VarCorr(mixed)$team[1, 1])
mixed_or <- cbind(fixed = exp(coef(model_final)), mixed = exp(lme4::fixef(mixed)))
singular <- lme4::isSingular(mixed)

# Preserve original diagnostic outputs and add a compact report figure.
png("outputs/graphs/q1_injury_position.png", 1000, 700)
barplot(100 * prop.table(position_table, 1)[, "1"], ylab = "Injured (%)",
        xlab = "Position", main = "Injury rates by playing position")
dev.off()
png("outputs/graphs/q1_residuals.png", 1000, 700)
plot(p_hat, rstandard(model_final), xlab = "Fitted probability",
     ylab = "Standardised deviance residual")
abline(h = 0, lty = 2)
dev.off()
png("outputs/graphs/q1_cooks.png", 1000, 700)
plot(cooks, ylab = "Cook's distance", xlab = "Player index", type = "h")
dev.off()
png("outputs/graphs/q1_calibration.png", 1000, 700)
plot(expected/ng, observed/ng, xlim = c(0, .6), ylim = c(0, .6),
     xlab = "Predicted injury proportion", ylab = "Observed injury proportion", pch = 19)
abline(0, 1, lty = 2)
dev.off()

# Supplementary Figure S1: two bands are expected for a yes or no outcome
pdf("outputs/graphs/q1_residuals.pdf", width = 6.5, height = 3)
par(mar = c(4, 4, 0.6, 0.6), las = 1)
plot(p_hat, rstandard(model_final), col = ifelse(players$injured == 1, "#C06C37", "#365F91"),
     xlab = "Fitted probability of injury", ylab = "Standardised deviance residual")
abline(h = 0, lty = 2)
legend("topright", c("Injured", "Not injured"), col = c("#C06C37", "#365F91"), pch = 1, bty = "n")
dev.off()

pdf("outputs/graphs/q1_three_panels.pdf", width = 8.2, height = 2.55)
par(mfrow = c(1,3), mar = c(3.6,4,1.8,.6), mgp = c(2.4,.6,0),
    tcl = -.25, las = 1, cex = .92)
pal <- c("#365F91", "#C06C37", "#3E8560")
matplot(1:3, 100 * rate, type = "b", pch = 15:17, lty = 1, lwd = 1.5, col = pal,
        ylim = c(0, 58), xaxt = "n", xlab = "Training load", ylab = "Injured (%)",
        main = "(a) Exploration")
axis(1, at = 1:3, labels = rownames(rate))
legend("topleft", legend = colnames(rate), title = "Age", col = pal,
       pch = 15:17, lty = 1, bty = "n", cex = .8)
plot(expected/ng, observed/ng, xlim = c(0,.6), ylim = c(0,.6), pch = 19,
     col = pal[1], xlab = "Predicted proportion", ylab = "Observed proportion",
     main = "(b) Calibration")
abline(0, 1, lty = 2, col = "grey45")
par(mgp = c(2.4, .6, 0))
plot(cooks, type = "h", col = "grey55", xlab = "Player index",
     ylab = "", main = "(c) Influence", xaxt = "n", yaxt = "n")
axis(1, at = c(0, 200, 400, 600), mgp = c(2.4, .6, 0))
axis(2, at = c(0, .01, .02, .03))
title(ylab = "Cook's distance", mgp = c(2.9, .6, 0))
points(top5, cooks[top5], pch = 19, col = pal[2])
dev.off()

capture.output(
  cat("Data and exploration\n"), summary(players),
  table(players$injured), position_table, position_test, prev_summary,
  count, round(rate, 3),
  cat("\nBackward elimination\n"), steps, additive_vs_final,
  cat("\nCurved terms\n"), curved,
  cat("\nFinal model\n"), summary(model_final), load_or, age5_or, prev_or, profiles,
  cat("\nExtra checks\n"), load_or_by_age, keep_load_prev, load_or_30_m4, other_aic, two_prev_ci,
  cat("\nCalibration (10 groups)\n"), calibration,
  c(HL = HL, df = length(ng)-2, p = HL_p), HL_by_groups,
  cat("\nInfluence check\n"), data.frame(player = top5, Cooks = cooks[top5]),
  comparison, interaction_without,
  cat("\nClub random intercept\n"), c(variance = club_var, singular = singular),
  mixed_or, summary(mixed),
  file = "outputs/model_results/q1_results.txt"
)
print(steps); print(load_or); print(prev_or); print(profiles)
print(c(HL = HL, p = HL_p)); print(comparison)
print(c(club_variance = club_var, singular = singular)); print(mixed_or)
