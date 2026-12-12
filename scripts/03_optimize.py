from pathlib import Path
import pandas as pd,numpy as np,json,time
from scipy.optimize import milp,Bounds,LinearConstraint
from scipy.stats import poisson
from sklearn.cluster import KMeans
from sklearn.preprocessing import StandardScaler
R=Path(__file__).resolve().parents[1]; O=R/'outputs'; A=360; C=10.; S=160; L=3; U=60; EPS=.01

def solve(d,w,sh,method,A=A,c=C,S=S,L=L,U=U):
 d=np.asarray(d,float);w=np.asarray(w,float);sh=np.asarray(sh);n=len(d);x=np.full(n,L,dtype=int); group=[np.flatnonzero(sh==s) for s in ['Night','Morning','Evening']];
 if n*L>A or any(len(g)*L>S for g in group):raise ValueError('Infeasible minimum bounds')
 if method=='MILP' or method=='Standard MILP':
  mat=np.vstack([np.column_stack([np.eye(n)*c,np.eye(n)]),np.r_[np.ones(n),np.zeros(n)][None,:],*[np.r_[np.isin(np.arange(n),g).astype(float),np.zeros(n)][None,:] for g in group]])
  objective=np.r_[np.full(n,EPS),w if method=='MILP' else np.ones(n)];res=milp(objective,integrality=np.r_[np.ones(n),np.zeros(n)],bounds=Bounds(np.r_[np.full(n,L),np.zeros(n)],np.r_[np.full(n,U),np.full(n,np.inf)]),constraints=LinearConstraint(mat,np.r_[d,-np.inf,-np.inf,-np.inf,-np.inf],np.r_[np.full(n,np.inf),A,S,S,S]),options={'time_limit':5})
  if res.status!=0:raise RuntimeError(f'MILP status {res.status}: {res.message}')
  x=np.rint(res.x[:n]).astype(int)
 else:
  for _ in range(A-x.sum()):
   avail=np.array([x[i]<U and x[sh==sh[i]].sum()<S for i in range(n)]); gain=w*np.minimum(c,np.maximum(d-c*x,0))-EPS
   if not avail.any():break
   if method=='Equal': score=-x.astype(float)
   elif method=='Proportional':score=A*d/max(d.sum(),1)-x
   elif method=='Greedy':
    if gain[avail].max()<=0:break
    score=gain
   else:raise ValueError(method)
   x[np.argmax(np.where(avail,score,-np.inf))]+=1
 assert (x>=L).all() and (x<=U).all() and x.sum()<=A and all(x[g].sum()<=S for g in group)
 return x

def solve_balanced(d,w,sh,A=120,c=10,S=160,L=3,U=60):
 """Maximize feasible minimum coverage, then minimize weighted unmet demand."""
 d=np.asarray(d,float);w=np.asarray(w,float);sh=np.asarray(sh);n=len(d)
 if len(set(sh))!=1 or np.any(d<0) or n*L>min(A,S):raise ValueError('Invalid single-shift resource bounds')
 budget=min(A,S)
 candidates=sorted({0.,1.,*[min(1.,c*k/q) for q in d if q>0 for k in range(L,U+1)]},reverse=True)
 for floor in candidates:
  lower=np.maximum(L,np.ceil(floor*d/c-1e-9)).astype(int)
  if lower.sum()<=budget and (lower<=U).all():break
 mat=np.vstack([np.column_stack([np.eye(n)*c,np.eye(n)]),np.r_[np.ones(n),np.zeros(n)][None,:]])
 res=milp(np.r_[np.full(n,EPS),w],integrality=np.r_[np.ones(n),np.zeros(n)],bounds=Bounds(np.r_[lower,np.zeros(n)],np.r_[np.full(n,U),np.full(n,np.inf)]),constraints=LinearConstraint(mat,np.r_[d,-np.inf],np.r_[np.full(n,np.inf),budget]),options={'time_limit':5})
 if res.status!=0:raise RuntimeError(f'Balanced MILP status {res.status}: {res.message}')
 x=np.rint(res.x[:n]).astype(int)
 assert (x>=lower).all() and (x<=U).all() and x.sum()<=budget
 return x,float(floor)

def evaluate(x,d,w,c=C):
 d=np.asarray(d,float);u=np.maximum(d-c*x,0);return {'used':int(x.sum()),'demand':float(d.sum()),'shortage':float(u.sum()),'weighted_shortage':float(w@u),'objective':float(w@u+EPS*x.sum()),'coverage':float(100*(1-u.sum()/d.sum())),'utilization':float(100*np.minimum(d,c*x).sum()/(c*x.sum()))}
if __name__=='__main__':
 d=pd.read_csv(O/'shift_series.csv');tr=d[d.split=='train'];g=tr.groupby(['borough','shift']);p=g.agg(mean=('calls','mean'),variance=('calls','var'),p90=('calls',lambda x:x.quantile(.9)),valid=('valid','sum'),delayed=('delayed','sum')).reset_index();p['weight']=1+p.delayed/p.valid;p['dispersion']=p.variance/p['mean'];p['capacity']=np.ceil(p['mean']*1.15).astype(int); p['poisson_overload']=poisson.sf(p.capacity,p['mean']);p['empirical_overload']=[(g.get_group((r.borough,r['shift'])).calls>r.capacity).mean() for _,r in p.iterrows()];p['empirical_delay']=p.delayed/p.valid; p['cluster']=KMeans(n_clusters=3,n_init=20,random_state=42).fit_predict(StandardScaler().fit_transform(p[['mean','variance','empirical_delay']]));p.to_csv(O/'risk_groups.csv',index=False);sh=p['shift'].to_numpy();w=p.weight.to_numpy(); methods=['Equal','Proportional','Greedy','Standard MILP','MILP'];sc=[];details=[];sens=[]
 for scenario,col in [('Normal','mean'),('Peak stress (marginal P90)','p90')]:
  dem=p[col].to_numpy()
  for method in methods:
   x=solve(dem,w,sh,method); ev=evaluate(x,dem,w);sc.append(dict(scenario=scenario,method=method,**ev));details+= [dict(scenario=scenario,method=method,borough=r.borough,shift=r['shift'],demand=dem[i],allocation=int(x[i]),shortage=float(max(0,dem[i]-C*x[i]))) for i,(_,r) in enumerate(p.iterrows())]
  for f in range(240,481,30):
   for method in methods:
    x=solve(dem,w,sh,method,A=f);sens.append(dict(scenario=scenario,fleet=f,method=method,**evaluate(x,dem,w)))
 pd.DataFrame(sc).to_csv(O/'or_comparison.csv',index=False);pd.DataFrame(details).to_csv(O/'or_detail.csv',index=False);pd.DataFrame(sens).to_csv(O/'or_sensitivity.csv',index=False)
 # Exact solver benchmark of forecast-driven daily plans on realized demand. All 15 units planned before Night begins.
 day=pd.read_csv(O/'day_ahead_forecasts.csv'); experiments=[]; allocations=[]; selected=['Equal','Proportional','Greedy','Standard MILP','MILP']; historical=p.set_index(['borough','shift'])['mean']; keys=pd.MultiIndex.from_frame(p[['borough','shift']]);
 for date,rows in day.groupby('date'):
  for model, m in rows.groupby('model'):
   m=m.set_index(['borough','shift']).reindex(keys); assert m.actual.notna().all(); actual=m.actual.to_numpy(); pred=m.predicted.to_numpy(); x=solve(pred,w,sh,'MILP'); ev=evaluate(x,actual,w);experiments.append(dict(date=date,model=model,method='MILP',**ev));allocations.extend(dict(date=date,model=model,borough=b,shift=s,predicted=float(pred[i]),actual=int(actual[i]),allocation=int(x[i]),shortage=float(max(0,actual[i]-C*x[i]))) for i,(b,s) in enumerate(keys))
  # historical-only baseline on the same realized days
  x=solve(historical.reindex(keys).to_numpy(),w,sh,'MILP');experiments.append(dict(date=date,model='Training group mean',method='MILP',**evaluate(x,actual,w)))
 e=pd.DataFrame(experiments);e.to_csv(O/'or_daily_backtest.csv',index=False);pd.DataFrame(allocations).to_csv(O/'or_day_allocations.csv',index=False);summary=e.groupby('model').agg(days=('date','nunique'),demand=('demand','sum'),shortage=('shortage','sum'),weighted_shortage=('weighted_shortage','sum'),mean_used=('used','mean')).reset_index();summary['coverage']=100*(1-summary.shortage/summary.demand);summary.to_csv(O/'forecast_to_or.csv',index=False);print('OR complete',summary.to_string(index=False),flush=True)
