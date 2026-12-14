
# MTH6134 Statistical Modelling II
# Week 10 - Specialised Models
# Aziz Choudhury

# Aim: Investigate whether specialised models improve upon
# standard Poisson regression for Ashford's goals scored.


# 1. Data preparation and exploration

matches <- read.csv("ashford_matches.csv")

str(matches)
summary(matches)
colSums(is.na(matches))

matches$home_away <- factor(matches$home_away,
                            levels = c("Away", "Home"))

stopifnot(nrow(matches) == 46, !anyNA(matches))

# Compare the observed mean and variance of goals scored
mean(matches$goals_scored)
var(matches$goals_scored)

aggregate(goals_scored ~ home_away, data = matches, mean)
aggregate(goals_scored ~ home_away, data = matches, var)

# Include all possible observed goal counts, including gaps
barplot(table(factor(matches$goals_scored,
                     levels = 0:max(matches$goals_scored))),
        main = "Distribution of goals scored",
        xlab = "Goals scored", ylab = "Frequency",
        col = "steelblue")


# 2. Original Poisson model

# Reproduce the original Q2 model as a baseline
pois <- glm(goals_scored ~ home_away + opponent_rank,
            family = poisson, data = matches)

summary(pois)
exp(coef(pois))
exp(confint.default(pois))


# 3. Goodness of fit and overdispersion

# Poisson regression assumes equal conditional mean and variance
# A dispersion estimate substantially above 1 suggests overdispersion

pearson <- residuals(pois, type = "pearson")
X2 <- sum(pearson^2)
dispersion <- X2 / df.residual(pois)

dispersion
pchisq(X2, df.residual(pois), lower.tail = FALSE)
pchisq(deviance(pois), df.residual(pois), lower.tail = FALSE)

plot(fitted(pois), pearson,
     xlab = "Fitted goals", ylab = "Pearson residuals",
     main = "Poisson residuals", pch = 19)
abline(h = 0, col = "red", lty = 2)


# 4. Check for excess zeros

# Under the Poisson model, P(Y = 0) = exp(-mu)
observed_zeros <- sum(matches$goals_scored == 0)
expected_zeros <- sum(exp(-fitted(pois)))

c(Observed = observed_zeros, Expected = expected_zeros)

# Simulate scoreless matches under the fitted Poisson model
set.seed(123)
sim <- simulate(pois, nsim = 2000)
sim_zeros <- colSums(sim == 0)

quantile(sim_zeros, c(0.025, 0.975))
(sum(sim_zeros >= observed_zeros) + 1) / 2001

hist(sim_zeros, breaks = seq(-0.5, max(sim_zeros) + 0.5, 1),
     main = "Simulated number of scoreless matches",
     xlab = "Number of scoreless matches", col = "lightblue",
     xlim = range(c(0, sim_zeros, observed_zeros)))
abline(v = observed_zeros, col = "red", lwd = 2)


# 5. Negative binomial regression

# Allows the conditional variance to exceed the mean
library(MASS)

nb <- glm.nb(goals_scored ~ home_away + opponent_rank,
             data = matches)

summary(nb)
nb$theta
nb$SE.theta
nb$converged

exp(coef(nb))
exp(confint.default(nb))


# 6. Investigate non-linearity in opponent rank

# Centre rank before adding a quadratic term
matches$rank_c <- matches$opponent_rank -
  mean(matches$opponent_rank)

quad <- glm(goals_scored ~ home_away + rank_c + I(rank_c^2),
            family = poisson, data = matches)

summary(quad)

# Test whether adding curvature improves the model
anova(pois, quad, test = "Chisq")


# 7. Model comparison

# Lower AIC and BIC indicate a preferable balance
# between model fit and complexity

AIC(pois, nb, quad)
BIC(pois, nb, quad)

# Compare home advantage across the three models
home_effect <- function(model) {
  b <- coef(model)["home_awayHome"]
  se <- sqrt(vcov(model)["home_awayHome", "home_awayHome"])
  exp(c(RR = unname(b), Lower = unname(b - 1.96 * se),
        Upper = unname(b + 1.96 * se)))
}

rbind(Poisson = home_effect(pois),
      Negative_Binomial = home_effect(nb),
      Quadratic = home_effect(quad))


# 8. Sensitivity analysis

# Investigate whether an influential match drives the results
cooks <- cooks.distance(pois)
influential <- which.max(cooks)

matches[influential, ]
cooks[influential]

plot(cooks, type = "h", main = "Cook's distance",
     xlab = "Match number", ylab = "Cook's distance")
abline(h = 4/nrow(matches), col = "red", lty = 2)

# Exclude the observation temporarily to assess sensitivity
reduced <- matches[-influential, ]

pois2 <- update(pois, data = reduced)
nb2 <- update(nb, data = reduced)
quad2 <- update(quad, data = reduced)

# Check whether dispersion and model preference change
c(Original = dispersion,
  Reduced = sum(residuals(pois2, type = "pearson")^2) /
    df.residual(pois2))

AIC(pois2, nb2, quad2)

# Compare original and reduced Poisson rate ratios
cbind(Original = exp(coef(pois)),
      Reduced = exp(coef(pois2)))

exp(confint.default(pois2))

# Record software versions for reproducibility
sessionInfo()
