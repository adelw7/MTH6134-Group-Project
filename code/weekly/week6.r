# MTH6134 Statistical Modelling II, Group L
# Week 6: Poisson model for goals scored, first look at the match data
# Run from the repository root (open MTH6134.Rproj).

# The data must be read before anything else uses it
matches <- read.csv("ashford_matches.csv")

class(matches)
names(matches)
head(matches)
summary(matches)

aggregate(goals_scored ~ home_away,
          data = matches,
          mean)

poisson_model <- glm(goals_scored ~ home_away + opponent_rank,
                     family = "poisson",
                     data = matches)
summary(poisson_model)
exp(coef(poisson_model))
deviance(poisson_model) / df.residual(poisson_model)

boxplot(goals_scored ~ home_away,
        data = matches,
        main = "Goals Scored at Home and Away",
        xlab = "Match Location",
        ylab = "Number of Goals Scored",
        col = "lightblue")

plot(matches$opponent_rank,
     matches$goals_scored,
     main = "Goals Scored Against Different Opponents",
     xlab = "Opponent League Rank",
     ylab = "Goals Scored",
     pch = 19)

# Save the boxplot (week6_graph.png is written to the working directory)
png("week6_graph.png", width = 800, height = 600)
boxplot(goals_scored ~ home_away,
        data = matches,
        main = "Goals Scored at Home and Away",
        xlab = "Match Location",
        ylab = "Number of Goals Scored")
dev.off()
