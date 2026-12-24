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
players$load_band <- cut(players$training_load, breaks = c(0, 2, 4, 5),
                         labels = c("1-2", "3-4", "5"))
count <- xtabs(~ prev_injuries + load_band, players)
injured_count <- xtabs(injured ~ prev_injuries + load_band, players)
rate <- injured_count / count

# Selection: likelihood ratio tests, testing one term at a time.
# Check the interaction suggested by the joint exploratory plot first.
m_interaction <- glm(injured ~ age + training_load * prev_injuries + bmi + position,
                     family = binomial(), data = players)
model_full <- glm(injured ~ age + training_load + prev_injuries + bmi + position,
                  family = binomial(), data = players)
m_no_bmi <- update(model_full, . ~ . - bmi)
model_reduced <- update(m_no_bmi, . ~ . - position)
interaction_test <- anova(model_full, m_interaction, test = "Chisq")
step1 <- drop1(model_full, test = "Chisq")
step2 <- drop1(m_no_bmi, test = "Chisq")
step3 <- drop1(model_reduced, test = "Chisq")

# Coefficients and Wald confidence intervals
or <- exp(cbind(OR = coef(model_reduced), confint.default(model_reduced)))
age5 <- exp(5 * c(coef(model_reduced)["age"], confint.default(model_reduced)["age", ]))
profiles <- data.frame(age = c(22, 30), training_load = c(2, 4),
                       prev_injuries = c(0, 2))
profiles$predicted_injury <- predict(model_reduced, newdata = profiles, type = "response")

# Hosmer-Lemeshow: group into ten equally sized groups, breaking ties
# by original row order. Ungrouped binary deviance/df is not a fit test.
p_hat <- fitted(model_reduced)
g <- ceiling(rank(p_hat, ties.method = "first") / length(p_hat) * 10)
ng <- as.numeric(table(g))
observed <- as.numeric(tapply(players$injured, g, sum))
expected <- as.numeric(tapply(p_hat, g, sum))
HL <- sum((observed - expected)^2 / (expected * (1 - expected / ng)))
HL_p <- pchisq(HL, df = length(ng) - 2, lower.tail = FALSE)
calibration <- data.frame(group = seq_along(ng), n = ng,
                          observed = observed, expected = expected)

# Influence: refit after removing the five largest Cook's distances.
cooks <- cooks.distance(model_reduced)
top5 <- order(cooks, decreasing = TRUE)[1:5]
model_sensitivity <- update(model_reduced, data = players[-top5, ])
comparison <- cbind(Full = exp(coef(model_reduced)),
                    Without_top5 = exp(coef(model_sensitivity)))

# Within-club dependence: random-intercept logistic model.
# The near-zero variance is a boundary estimate, not proof of independence.
if (!requireNamespace("lme4", quietly = TRUE)) {
  stop("Install lme4 before running: install.packages('lme4')")
}
mixed <- lme4::glmer(injured ~ age + training_load + prev_injuries + (1 | team),
                      family = binomial(), data = players, nAGQ = 15)
club_var <- as.numeric(lme4::VarCorr(mixed)$team[1, 1])
mixed_or <- exp(lme4::fixef(mixed))
singular <- lme4::isSingular(mixed)

# Preserve original diagnostic outputs and add a compact report figure.
png("outputs/graphs/q1_injury_position.png", 1000, 700)
barplot(100 * prop.table(position_table, 1)[, "1"], ylab = "Injured (%)",
        xlab = "Position", main = "Injury rates by playing position")
dev.off()
png("outputs/graphs/q1_residuals.png", 1000, 700)
plot(p_hat, rstandard(model_reduced), xlab = "Fitted probability",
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

pdf("outputs/graphs/q1_three_panels.pdf", width = 10.2, height = 3.15)
par(mfrow = c(1,3), mar = c(4,4,2.2,.8), mgp = c(2.4,.75,0),
    tcl = -.25, las = 1, cex = .92)
pal <- c("#365F91", "#C06C37", "#3E8560")
matplot(as.numeric(rownames(rate)), 100 * rate, type = "b", pch = 1:3,
        lty = 1, col = pal, ylim = c(0,65), xlab = "Previous injuries",
        ylab = "Injured (%)", main = "(a) Exploration")
legend("topleft", legend = colnames(rate), title = "Training load",
       col = pal, pch = 1:3, lty = 1, bty = "n", cex = .8)
plot(expected/ng, observed/ng, xlim = c(0,.6), ylim = c(0,.6), pch = 19,
     col = pal[1], xlab = "Predicted proportion", ylab = "Observed proportion",
     main = "(b) Calibration")
abline(0, 1, lty = 2, col = "grey45")
plot(cooks, type = "h", col = "grey55", xlab = "Player index",
     ylab = "Cook's distance", main = "(c) Influence")
points(top5, cooks[top5], pch = 19, col = pal[2])
dev.off()

capture.output(
  cat("Data and exploration\n"), summary(players),
  table(players$injured), position_table, position_test, prev_summary,
  count, round(rate, 3),
  cat("\nInteraction test\n"), interaction_test,
  cat("\nBackward elimination\n"), step1, step2, step3,
  cat("\nFinal model\n"), summary(model_reduced), or, age5, profiles,
  cat("\nCalibration (10 groups)\n"), calibration,
  c(HL = HL, df = length(ng)-2, p = HL_p),
  cat("\nInfluence check\n"), data.frame(player = top5, Cooks = cooks[top5]),
  comparison,
  cat("\nClub random intercept\n"), c(variance = club_var, singular = singular),
  mixed_or, summary(mixed),
  file = "outputs/model_results/q1_results.txt"
)
print(step1); print(step2); print(step3)
print(or); print(c(HL = HL, p = HL_p)); print(comparison)
print(c(club_variance = club_var, singular = singular)); print(mixed_or)
