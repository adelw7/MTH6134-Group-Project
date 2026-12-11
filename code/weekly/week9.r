# MTH6134 Week 9: three-way contingency tables
# Run in the folder containing league_players.csv.
p <- read.csv('league_players.csv')
stopifnot(nrow(p)==620, !anyNA(p),
          all(p$injured %in% 0:1),
          all(p$training_load %in% 1:5))
p$L <- cut(p$training_load,c(0,2,3,5),
           labels=c('Low','Moderate','High'))
p$H <- factor(p$prev_injuries>0, levels=c(FALSE,TRUE),
              labels=c('No','Yes'))
p$I <- factor(p$injured, levels=0:1, labels=c('No','Yes'))
d <- as.data.frame(xtabs(~ L+H+I, data=p))
print(d) # includes all 12 cells
# All two-way interactions; deviance compares to saturation.
all2 <- glm(Freq ~ L*H+L*I+H*I, family=poisson, data=d)
gof <- function(f) {
  G <- deviance(f); df <- df.residual(f)
  c(G2=G, df=df, p=pchisq(G,df,lower.tail=FALSE), AIC=AIC(f))
}
print(gof(all2)); print(drop1(all2,test='Chisq'))
# Remove LH; confirm that neither remaining edge can be removed.
final <- update(all2, . ~ . - L:H)
print(anova(final,all2,test='Chisq'))
print(drop1(final,test='Chisq')); print(gof(final))
# Conditional ORs: exponentiate only the injury interactions.
b <- coef(final); se <- sqrt(diag(vcov(final)))
idx <- grepl(':IYes$',names(b))
print(exp(cbind(OR=b, lower=b-1.96*se,
                upper=b+1.96*se)[idx,]))
# Conditional independence gives a closed-form expected count.
obs <- xtabs(~ L+H+I,data=p)
expected <- obs
for (i in dimnames(obs)$I) {
  slice <- obs[,,i]
  expected[,,i] <- outer(rowSums(slice),colSums(slice))/sum(slice)
}
stopifnot(isTRUE(all.equal(as.vector(expected),fitted(final),
                          check.attributes=FALSE,tolerance=1e-6)))

# Residual diagnostics and observed/fitted cell counts.
d$Fitted <- fitted(final)
d$StdPearson <- rstandard(final,type='pearson')
print(d)
print(c(min_expected=min(d$Fitted),
        max_abs_stdres=max(abs(d$StdPearson)),
        X2=sum(residuals(final,type='pearson')^2)))
# Within-stratum observed/fitted injury percentages.
for (l in levels(p$L)) for (h in levels(p$H)) {
  s <- d[d$L==l & d$H==h,]
  print(c(load=l,history=h,
          observed=100*s$Freq[s$I=='Yes']/sum(s$Freq),
          fitted=100*s$Fitted[s$I=='Yes']/sum(s$Fitted)))
}
# Ordinary logistic model corresponds to all2, not final.
logit <- glm(injured ~ L+H, family=binomial, data=p)
print(exp(coef(logit)))
# Sensitivity: use all five load levels; retain zero counts.
p$L5 <- factor(p$training_load, levels=1:5)
d5 <- as.data.frame(xtabs(~ L5+H+I,data=p))
a5 <- glm(Freq ~ L5*H+L5*I+H*I,family=poisson,data=d5)
f5 <- update(a5,. ~ . - L5:H)
print(gof(a5)); print(gof(f5))
print(anova(f5,a5,test='Chisq')); print(min(fitted(f5)))
