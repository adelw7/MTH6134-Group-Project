"""Independent numerical cross-check of Q1. AI-assisted; not an R run.
Run from repository root: python code/q1_independent_check.py.
Requires numpy, pandas, scipy and matplotlib. The R script is the primary
analysis and regenerates the corresponding plot and R output.
"""
import numpy as np
import pandas as pd
from scipy.special import expit, logsumexp
from scipy.optimize import minimize
from scipy.stats import chi2, chi2_contingency
from numpy.polynomial.hermite import hermgauss
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

p = pd.read_csv('league_players.csv')
assert len(p) == 620 and not p.isna().any().any()
y = p.injured.to_numpy()
def fit(X, y):
    def obj(b):
        eta = X @ b
        return np.sum(np.logaddexp(0, eta) - y*eta), X.T @ (expit(eta)-y)
    r = minimize(obj, np.zeros(X.shape[1]), jac=True, method='BFGS',
                 options={'gtol': 1e-7})
    assert np.max(np.abs(obj(r.x)[1])) < 1e-4, r.message
    ph = expit(X @ r.x)
    w = ph*(1-ph)
    cov = np.linalg.inv((X.T*w) @ X)
    return r.fun, r.x, ph, cov

X = np.c_[np.ones(len(p)), p[['age','training_load','prev_injuries']].to_numpy()]
pos = pd.get_dummies(p.position, drop_first=True, dtype=float).to_numpy()
Xpos = np.c_[X,pos]
Xfull = np.c_[Xpos,p.bmi]
Xint = np.c_[Xfull,p.training_load*p.prev_injuries]
err,b,ph,C=fit(X,y)
def lr(reduced,full,df):
    stat=2*(fit(reduced,y)[0]-fit(full,y)[0])
    return stat, df, chi2.sf(stat,df)

lines=["INDEPENDENT PYTHON NUMERICAL CROSS-CHECK — NOT R OUTPUT",
       f"Rows: {len(p)}, injured: {y.sum()}, teams: {p.team.nunique()}",
       "Term, LR, df, p"]
for name, red, full, df in [
    ('load x prior injuries',Xfull,Xint,1),('BMI',Xpos,Xfull,1),
    ('position',X,Xpos,3),('age',np.delete(X,1,axis=1),X,1),
    ('training load',np.delete(X,2,axis=1),X,1),
    ('prior injuries',np.delete(X,3,axis=1),X,1)]:
    stat,d,pval=lr(red,full,df)
    lines.append(f'{name}: {stat:.6f}, {d}, {pval:.8g}')
lines.append("Wald ORs and 95% CIs")
for i,name in enumerate(['intercept','age','training load','prior injuries']):
    ci=np.exp(b[i]+np.array([-1,1])*1.95996398454*np.sqrt(C[i,i]))
    lines.append(f'{name}: {np.exp(b[i]):.6f} ({ci[0]:.6f}, {ci[1]:.6f})')
ci=np.exp(5*(b[1]+np.array([-1,1])*1.95996398454*np.sqrt(C[1,1])))
lines.append(f'Five years of age: {np.exp(5*b[1]):.6f} ({ci[0]:.6f}, {ci[1]:.6f})')
for a,t,i in [(22,2,0),(30,4,2)]:
    lines.append(f'Profile {a}, {t}, {i}: {expit(np.dot([1,a,t,i],b)):.6f}')
group=np.ceil(pd.Series(ph).rank(method='first').to_numpy()/len(p)*10).astype(int)
g=pd.DataFrame({'g':group,'y':y,'ph':ph}).groupby('g').agg(
    n=('y','size'), observed=('y','sum'),expected=('ph','sum'))
hl=((g.observed-g.expected)**2/(g.expected*(1-g.expected/g.n))).sum()
lines.append(f'HL equal counts: {hl:.6f}, df=8, p={chi2.sf(hl,8):.8g}')
lines.append(g.to_string())
stat,pval,df,_=chi2_contingency(pd.crosstab(p.position,p.injured))
lines.append(f'Position raw chi-square: {stat:.6f}, df={df}, p={pval:.8g}')
hat=ph*(1-ph)*np.einsum('ij,jk,ik->i',X,C,X)
cook=(y-ph)**2/(ph*(1-ph))*hat/(4*(1-hat)**2)
top=np.argsort(-cook)[:5]
mask=np.ones(len(p),bool);mask[top]=False
lines.append(f'Top five (one-indexed): {list(top+1)}; Cook distances: {cook[top]}')
lines.append(f'Original slope ORs: {np.exp(b[1:])}; excluding top five: {np.exp(fit(X[mask],y[mask])[1][1:])}')

# Independent random-intercept likelihood via Gauss-Hermite integration.
idx=[np.asarray(a) for a in p.groupby('team').indices.values()]
Z=X.copy(); Z[:,1:]-=X[:,1:].mean(0)
bc=b.copy();bc[0]=b[0]+np.dot(b[1:],X[:,1:].mean(0))
for nq in [20,40,80]:
    z,w=hermgauss(nq); lw=np.log(w)-.5*np.log(np.pi)
    def obj(v):
        e=Z@v[:4]; u=np.sqrt(2)*np.exp(v[4])*z; val=0
        for ix in idx:
            a=e[ix,None]+u[None,:]
            val+=logsumexp(lw+(y[ix,None]*a-np.logaddexp(0,a)).sum(0))
        return -val
    r=minimize(obj,np.r_[bc,np.log(.25)],method='L-BFGS-B',
        bounds=[(None,None)]*4+[(-14,2)],options={'ftol':1e-13,'gtol':1e-7})
    assert r.success
    lines.append(f'Club variance near boundary ({nq} nodes): {np.exp(2*r.x[4]):.9g}; slope ORs {np.exp(r.x[1:4])}')
lines.append('Interpretation: near-zero variance boundary; fixed effects essentially unchanged.')
p['load_band']=pd.cut(p.training_load,[0,2,4,5],labels=['1–2','3–4','5'])
summary=p.groupby(['prev_injuries','load_band'],observed=False).injured.agg(['size','mean'])
lines.append(summary.to_string())
Path('outputs/model_results').mkdir(parents=True,exist_ok=True)
Path('outputs/graphs').mkdir(parents=True,exist_ok=True)
Path('outputs/model_results/q1_independent_check.txt').write_text('\n'.join(lines)+'\n')

# Report figure; same data and panel design as the R script.
plt.rcParams.update({'font.size':10,'axes.spines.top':False,'axes.spines.right':False,
                     'pdf.fonttype':42,'axes.titlesize':11})
fig, ax=plt.subplots(1,3,figsize=(10.2,3.15),layout='constrained')
colors=['#365F91','#C06C37','#3E8560']
for k,(band,col,marker) in enumerate(zip(['1–2','3–4','5'],colors,['o','s','^'])):
    s=summary.xs(band,level='load_band')
    ax[0].plot(s.index,100*s['mean'],color=col,marker=marker,ms=4,lw=1.2,label=band)
ax[0].set(title='(a) Exploration',xlabel='Previous injuries',ylabel='Injured (%)',ylim=(0,65),xticks=range(5))
ax[0].legend(title='Training load',loc='upper left',frameon=False,fontsize=8,title_fontsize=8)
ax[1].plot([0,.6],[0,.6],'--',color='0.55',lw=1)
ax[1].scatter(g.expected/g.n,g.observed/g.n,c=colors[0],s=21)
ax[1].set(title='(b) Calibration',xlabel='Predicted proportion',ylabel='Observed proportion',xlim=(0,.6),ylim=(0,.6))
ax[2].vlines(np.arange(1,len(y)+1),0,cook,color='0.55',lw=.6)
ax[2].scatter(top+1,cook[top],c=colors[1],s=16,zorder=3)
ax[2].set(title='(c) Influence',xlabel='Player index',ylabel="Cook's distance",ylim=(0,.028))
fig.savefig('outputs/graphs/q1_three_panels.pdf')
print('\n'.join(lines))
