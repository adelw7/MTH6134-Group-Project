# MTH6134 Statistical Modelling II, Group L
# Analysis 2: How are venue and opponent strength associated with goals scored?
# Consolidates existing Q2 analysis and Week 10 extensions
# Run from repository root: source("code/q2_goals.R")
# Packages: MASS, lme4 (install once if necessary).
# Reads ashford_matches.csv; writes results and Figure 2 under outputs/.

main <- function() {
  dir.create("outputs/graphs", recursive = TRUE, showWarnings = FALSE)
  dir.create("outputs/model_results", recursive = TRUE, showWarnings = FALSE)
  results_file <- "outputs/model_results/q2_results.txt"
  # Record all printed results; restore console output even if an error occurs.
  sink(results_file, split = TRUE)
  on.exit(sink(), add = TRUE)
  show <- function(...) print(...)
  section <- function(x) cat("\n####", x, "####\n")
  rr <- function(m) {
    b <- coef(m)
    se <- sqrt(diag(vcov(m)))
    cbind(Rate_ratio = exp(b), Lower_95 = exp(b - qnorm(.975)*se),
          Upper_95 = exp(b + qnorm(.975)*se))
  }
  dispersion <- function(m) sum(residuals(m, type = "pearson")^2) / df.residual(m)
  
  #### 1. Data and validation ####
  section("Data and validation")
  matches <- read.csv("ashford_matches.csv")
  stopifnot(all(c("goals_scored", "home_away", "opponent_rank") %in% names(matches)),
            nrow(matches) == 46, !anyNA(matches),
            all(matches$home_away %in% c("Away", "Home")),
            all(matches$goals_scored >= 0),
            all(matches$goals_scored == floor(matches$goals_scored)),
            all(matches$opponent_rank %in% 1:24))
  matches$home_away <- factor(matches$home_away, levels = c("Away", "Home"))
  # Final rank uniquely identifies an opponent within this league season.
  matches$opponent <- factor(matches$opponent_rank)
  pairs <- table(matches$opponent, matches$home_away)
  stopifnot(nrow(pairs) == 23, all(pairs == 1))
  show(dim(matches)); show(colSums(is.na(matches))); show(pairs)
  
  #### 2. Exploration ####
  section("Exploration")
  show(summary(matches))
  show(c(total = sum(matches$goals_scored), mean = mean(matches$goals_scored),
         variance = var(matches$goals_scored)))
  show(aggregate(goals_scored ~ home_away, matches, mean))
  show(aggregate(goals_scored ~ home_away, matches, var))
  show(table(matches$goals_scored))
  
  #### 3. Model selection ####
  section("Poisson model selection")
  m0 <- glm(goals_scored ~ 1, poisson, data = matches)
  m_home <- update(m0, . ~ home_away)
  m_rank <- update(m0, . ~ opponent_rank)
  pois <- update(m0, . ~ home_away + opponent_rank)
  m_int <- update(pois, . ~ home_away * opponent_rank)
  # Backward elimination: test interaction, then each main effect.
  show(anova(pois, m_int, test = "Chisq"))
  show(drop1(pois, test = "Chisq"))
  show(AIC(m0, m_home, m_rank, pois, m_int))
  
  #### 4. Goodness of fit and zero counts ####
  section("Goodness of fit")
  X2 <- sum(residuals(pois, type = "pearson")^2)
  show(c(deviance = deviance(pois), df = df.residual(pois),
         deviance_p = pchisq(deviance(pois), df.residual(pois), lower.tail = FALSE),
         Pearson_X2 = X2, dispersion = dispersion(pois),
         Pearson_p = pchisq(X2, df.residual(pois), lower.tail = FALSE)))
  # Simulate under fitted parameters; not an exact goodness-of-fit test.
  observed_zeros <- sum(matches$goals_scored == 0)
  show(c(observed_zeros = observed_zeros, expected_zeros = sum(exp(-fitted(pois)))))
  set.seed(123)
  sim_zeros <- colSums(simulate(pois, nsim = 2000) == 0)
  show(quantile(sim_zeros, c(.025, .975)))
  show(c(upper_tail_MC = (sum(sim_zeros >= observed_zeros) + 1)/2001))
  
  #### 5. Estimates and interpretation ####
  section("Selected model estimates")
  show(summary(pois)); show(rr(pois))
  show(c(rank_23_places_RR = exp(23 * coef(pois)["opponent_rank"])))
  new_data <- expand.grid(home_away = levels(matches$home_away),
                          opponent_rank = c(1, 24))
  pr <- predict(pois, newdata = new_data, type = "link", se.fit = TRUE)
  new_data$expected_goals <- exp(pr$fit)
  new_data$lower_95 <- exp(pr$fit - qnorm(.975)*pr$se.fit)
  new_data$upper_95 <- exp(pr$fit + qnorm(.975)*pr$se.fit)
  show(new_data)
  
  #### 6. Residuals and influence ####
  section("Influence diagnostics")
  std_res <- rstandard(pois, type = "deviance")
  cooks <- cooks.distance(pois)
  influential <- which.max(cooks)
  show(c(max_Cook = max(cooks), screening_threshold = 4/nrow(matches)))
  show(matches[influential, , drop = FALSE])
  show(which(cooks > 4/nrow(matches)))
  
  #### 7. Specialised models (Week 10) ####
  section("Negative binomial and quadratic rank models")
  # Negative binomial permits Var(Y) = mu + mu^2/theta.
  # Keep warnings visible and record them in the results file.
  fit_nb <- function(data) {
    withCallingHandlers(
      MASS::glm.nb(goals_scored ~ home_away + opponent_rank, data = data),
      warning = function(w) cat("NB warning:", conditionMessage(w), "\n"))
  }
  nb <- fit_nb(matches)
  show(summary(nb)); show(rr(nb))
  show(list(theta = nb$theta, SE_theta = nb$SE.theta,
            GLM_converged = nb$converged, theta_warning = nb$th.warn))
  matches$rank_c <- matches$opponent_rank - mean(matches$opponent_rank)
  quad <- glm(goals_scored ~ home_away + rank_c + I(rank_c^2),
              poisson, data = matches)
  show(summary(quad)); show(anova(pois, quad, test = "Chisq"))
  show(AIC(pois, nb, quad)); show(BIC(pois, nb, quad))
  show(rbind(Poisson = rr(pois)["home_awayHome", ],
             Negative_binomial = rr(nb)["home_awayHome", ],
             Quadratic = rr(quad)["home_awayHome", ]))
  
  #### 8. Sensitivity to the most influential match ####
  section("Sensitivity to influential match")
  reduced <- matches[-influential, , drop = FALSE]
  pois2 <- update(pois, data = reduced)
  quad2 <- update(quad, data = reduced)
  show(summary(pois2)); show(rr(pois2))
  show(cbind(original = exp(coef(pois)), reduced = exp(coef(pois2))))
  show(c(original_dispersion = dispersion(pois), reduced_dispersion = dispersion(pois2)))
  show(anova(pois2, quad2, test = "Chisq")); show(AIC(pois2, quad2))
  # NB can approach the Poisson boundary after removing this match.
  # Do not interpret its AIC if theta estimation fails.
  nb2 <- tryCatch(fit_nb(reduced), error = function(e) {
    cat("Reduced NB failed:", conditionMessage(e), "\n"); NULL
  })
  if (!is.null(nb2)) {
    show(list(theta = nb2$theta, SE_theta = nb2$SE.theta,
              GLM_converged = nb2$converged, theta_warning = nb2$th.warn))
  }
  
  #### 9. Opponent random intercept ####
  section("Opponent random intercept")
  mixed <- lme4::glmer(goals_scored ~ home_away + opponent_rank + (1 | opponent),
                       family = poisson, data = matches, nAGQ = 15)
  show(summary(mixed)); show(lme4::VarCorr(mixed))
  show(lme4::isSingular(mixed))
  show(mixed@optinfo$conv)
  b <- lme4::fixef(mixed)
  se <- sqrt(diag(as.matrix(vcov(mixed))))
  show(cbind(Rate_ratio = exp(b), Lower_95 = exp(b-qnorm(.975)*se),
             Upper_95 = exp(b+qnorm(.975)*se)))
  show(cbind(Poisson = exp(coef(pois)), Mixed = exp(b)))
  show(AIC(pois, mixed))
  # No ordinary chi-squared LRT: zero random-effect variance is a boundary.
  
  #### 10. Save tables ####
  section("Save coefficient and model comparison tables")
  coefs <- data.frame(Term = names(coef(pois)), rr(pois),
                      P_value = coef(summary(pois))[, 4], row.names = NULL)
  write.csv(coefs, "outputs/model_results/q2_coefficient_results.csv", row.names = FALSE)
  comparison <- AIC(m0, m_home, m_rank, pois, m_int, nb, quad)
  write.csv(data.frame(Model = rownames(comparison), comparison, row.names = NULL),
            "outputs/model_results/q2_model_comparison.csv", row.names = FALSE)
  
  #### 11. Figure 2 for the report ####
  # Match the compact three-panel layout of Figure 3.
  png("outputs/graphs/figure2_three_panels.png", width = 8, height = 2.5,
      units = "in", res = 300, pointsize = 10)
  tryCatch({
    par(mfrow = c(1, 3), mar = c(4, 4, 2, 0.6), mgp = c(2.2, 0.7, 0))
    cols <- c(Away = "#1F77B4", Home = "#FF7F0E")
    symbols <- c(Away = 1, Home = 19)
    plot(matches$opponent_rank, matches$goals_scored,
         col = cols[as.character(matches$home_away)],
         pch = symbols[as.character(matches$home_away)],
         xlab = "Opponent rank", ylab = "Goals scored", main = "Goals and fitted model")
    for (venue in levels(matches$home_away)) {
      nd <- data.frame(opponent_rank = seq(1, 24, length.out = 100),
                       home_away = factor(venue, levels = levels(matches$home_away)))
      lines(nd$opponent_rank, predict(pois, nd, type = "response"),
            col = cols[venue], lwd = 2)
    }
    legend("topleft", legend = names(cols), col = cols, pch = symbols,
           lty = 1, bty = "n", cex = .8)
    plot(fitted(pois), std_res, pch = 1, col = "grey40",
         xlab = "Fitted goals", ylab = "Standardised deviance residual",
         main = "Residuals against fitted")
    abline(h = 0, lty = 2)
    plot(cooks, type = "h", lwd = 1.5, ylim = c(0, max(cooks)*1.18),
         xlab = "Match number", ylab = "Cook's distance", main = "Influence diagnostics")
    abline(h = 4/nrow(matches), lty = 2, col = "grey40")
    points(influential, cooks[influential], col = "#D62728", pch = 19)
    text(influential, cooks[influential], paste("Match", influential),
         pos = 3, cex = .8, col = "#D62728")
  }, finally = dev.off())
  section("Session information")
  show(sessionInfo())
  cat("\nCompleted: Figure 2 and Q2 results saved.\n")
}

# Check dependencies before opening the output file.
stopifnot(requireNamespace("MASS", quietly = TRUE),
          requireNamespace("lme4", quietly = TRUE))
main()
