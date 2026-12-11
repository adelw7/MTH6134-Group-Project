# MTH6134 Week 8: two-way contingency tables
# Run in the folder containing the original two CSV files.
p <- read.csv('league_players.csv')
m <- read.csv('ashford_matches.csv')
stopifnot(nrow(p)==620, length(unique(p$team))==24,
          nrow(m)==46, !anyNA(p), !anyNA(m),
          all(p$injured %in% 0:1),
          all(p$training_load %in% 1:5))
p$load <- cut(p$training_load, c(0,2,3,5),
              labels=c('Low','Moderate','High'))
p$history <- factor(p$prev_injuries > 0,
                    levels=c(FALSE,TRUE), labels=c('No','Yes'))
p$injury <- factor(p$injured, levels=0:1, labels=c('No','Yes'))
m$result <- factor(sign(m$goals_scored-m$goals_conceded),
                   levels=-1:1, labels=c('Loss','Draw','Win'))
# Counts, row percentages, expected counts and adjusted residuals.
tabs <- list(Load=table(p$load,p$injury),
             History=table(p$history,p$injury),
             Position=table(p$position,p$injury),
             Venue=table(m$home_away,m$result))
tests <- lapply(tabs, chisq.test, correct=FALSE)
for (i in names(tabs)) {
  t <- tabs[[i]]; z <- tests[[i]]
  print(i); print(t); print(100*prop.table(t,1))
  print(z); print(z$expected); print(z$stdres)
  V <- sqrt(unname(z$statistic)/(sum(t)*min(dim(t)-1)))
  print(c(V=V, min_expected=min(z$expected)))
}
# Adjust the four primary tests, not the sensitivity analyses.
print(p.adjust(sapply(tests, function(z) z$p.value), 'holm'))
# Retain the original training scores for sensitivity analysis.
z5 <- chisq.test(table(p$training_load,p$injury), correct=FALSE)
print(z5); print(z5$expected)

# Odds ratios: reference row first, event column second.
OR <- function(t) {
  stopifnot(all(dim(t)==2), all(t>0))
  b <- log(t[2,2]*t[1,1]/(t[2,1]*t[1,2]))
  se <- sqrt(sum(1/t))
  exp(c(OR=b, lower=b-1.96*se, upper=b+1.96*se))
}
print(OR(tabs$Load[c(1,3),]))
print(OR(tabs$History))
win <- table(factor(m$home_away, levels=c('Away','Home')),
             factor(m$result=='Win', levels=c(FALSE,TRUE)))
print(OR(win))
# Compare the same history OR under the two model formulations.
d <- as.data.frame(tabs$History)
names(d) <- c('H','I','Freq')
ll <- glm(Freq ~ H*I, family=poisson, data=d)
logit <- glm(injured ~ history, family=binomial, data=p)
print(exp(coef(ll)['HYes:IYes']))
print(exp(coef(logit)['historyYes']))
