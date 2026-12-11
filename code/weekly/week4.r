# MTH6134 Statistical Modelling II, Group L
# Week 4: logistic regression of injury on training load
# Run from the repository root (open MTH6134.Rproj).

# Load the player dataset
players <- read.csv("league_players.csv")

# Look at the first six rows
head(players)

# Check the dataset dimensions
dim(players)

# Check the variable names
names(players)

# Check the structure of the data
str(players)
table(players$injured)
prop.table(table(players$injured)) * 100

# Fit a binomial logistic regression model
injury_model <- glm(injured ~ training_load,
                    family = binomial,
                    data = players)

# Display the model results
summary(injury_model)

# Calculate odds ratios
exp(coef(injury_model))
injury_model

# Predicted probability of injury at each training load
pred_probs <- predict(injury_model,
                      newdata = data.frame(training_load = 1:5),
                      type = "response")
pred_probs

plot(1:5, pred_probs,
     type = "b",
     xlab = "Training Load",
     ylab = "Predicted Probability of Injury",
     main = "Predicted Injury Probability by Training Load")
