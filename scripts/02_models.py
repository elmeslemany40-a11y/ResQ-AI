import os
os.environ.setdefault('OMP_NUM_THREADS','2');os.environ.setdefault('OPENBLAS_NUM_THREADS','2')
from pathlib import Path
import pandas as pd,numpy as np,json,joblib,torch,time
from torch import nn
from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder,StandardScaler
from sklearn.impute import SimpleImputer
from sklearn.pipeline import make_pipeline
from sklearn.linear_model import LogisticRegression,SGDClassifier
from sklearn.dummy import DummyClassifier
from sklearn.metrics import accuracy_score,precision_score,recall_score,f1_score,roc_auc_score,average_precision_score,confusion_matrix,roc_curve,precision_recall_curve,mean_absolute_error,mean_squared_error
from sklearn.neighbors import KNeighborsRegressor,KNeighborsClassifier
from sklearn.cluster import KMeans
from lightgbm import LGBMClassifier
from xgboost import XGBClassifier
R=Path(__file__).resolve().parents[1]; O=R/'outputs'; M=R/'models'; seed=42; torch.set_num_threads(2);torch.manual_seed(seed);np.random.seed(seed)
def write(name,x): (O/name).write_text(json.dumps(x,indent=2,allow_nan=False))
def metrics(y,p):
 h=p>=.5;return dict(accuracy=accuracy_score(y,h),precision=precision_score(y,h,zero_division=0),recall=recall_score(y,h,zero_division=0),f1=f1_score(y,h,zero_division=0),roc_auc=roc_auc_score(y,p),pr_auc=average_precision_score(y,p),confusion_matrix=confusion_matrix(y,h,labels=[0,1]).tolist())
def ml():
 a=json.loads((O/'audit.json').read_text()); d=pd.read_csv(O/'ml_sample.csv.gz'); d['dow']=pd.to_datetime(d.date).dt.dayofweek; d['month']=pd.to_datetime(d.date).dt.month; d['severity']=pd.to_numeric(d.INITIAL_SEVERITY_LEVEL_CODE,errors='coerce'); d['severity']=d.severity.where(d.severity.between(1,8)); d['split']=np.select([d.date<=a['train_end'],d.date<=a['valid_end']],['train','valid'],default='test'); features=['hour','dow','month','severity','borough','INITIAL_CALL_TYPE']; X=d[features]; y=d.delayed; masks={s:d.split.eq(s) for s in ['train','valid','test']}; prep=ColumnTransformer([('num',make_pipeline(SimpleImputer(strategy='median'),StandardScaler()),features[:4]),('cat',OneHotEncoder(handle_unknown='ignore'),features[4:])]); tr=prep.fit_transform(X[masks['train']]); sets={s:prep.transform(X[masks[s]]) for s in ['valid','test']}; joblib.dump(prep,M/'initial_preprocessor.joblib'); models={'Dummy':DummyClassifier(strategy='prior'),'Logistic Regression':LogisticRegression(max_iter=300,random_state=seed),'SGD':SGDClassifier(loss='log_loss',random_state=seed,max_iter=100),'XGBoost':XGBClassifier(n_estimators=140,max_depth=5,learning_rate=.1,n_jobs=2,random_state=seed,tree_method='hist'),'LightGBM':LGBMClassifier(n_estimators=200,num_leaves=31,learning_rate=.08,n_jobs=2,random_state=seed,verbosity=-1)}; results={}; pred={}
 for name,model in models.items():
  t=time.time();model.fit(tr,y[masks['train']]);elapsed=time.time()-t;results[name]={'train_seconds':elapsed};
  for s in ['valid','test']:
   p=model.predict_proba(sets[s])[:,1];results[name][s]=metrics(y[masks[s]],p)
   if s=='test':
    fpr,tpr,_=roc_curve(y[masks[s]],p); inds=np.linspace(0,len(fpr)-1,min(100,len(fpr))).astype(int); prec,rec,_=precision_recall_curve(y[masks[s]],p); j=np.linspace(0,len(prec)-1,min(100,len(prec))).astype(int);results[name]['roc']=[fpr[inds].tolist(),tpr[inds].tolist()];results[name]['pr']=[rec[j].tolist(),prec[j].tolist()]
  joblib.dump(model,M/('initial_'+name.lower().replace(' ','_')+'.joblib')); print('ML',name,results[name]['valid']['roc_auc'],flush=True)
 best=max(results,key=lambda k:results[k]['valid']['roc_auc']);write('ml_results.json',{'scenario':'Initial call only; dispatch time excluded','sampling':'Deterministic incident-ID hash 1/8; all splits sampled; no outcome-dependent sampling','split_counts':{s:int(m.sum()) for s,m in masks.items()},'features':features,'selected':best,'selection':'Highest validation ROC-AUC; fixed threshold 0.5','models':results,'call_types':d.INITIAL_CALL_TYPE.value_counts().head(30).index.tolist()});
 # export logistic regression parameters for real offline inference (not the best unless selected)
 mod=models['Logistic Regression']; cat=prep.named_transformers_['cat']; num=prep.named_transformers_['num'];write('offline_logistic.json',{'coef':mod.coef_[0].tolist(),'intercept':float(mod.intercept_[0]),'categories':[x.tolist() for x in cat.categories_],'mean':num.named_steps['standardscaler'].mean_.tolist(),'scale':num.named_steps['standardscaler'].scale_.tolist(),'median':num.named_steps['simpleimputer'].statistics_.tolist()})
class Net(nn.Module):
 def __init__(self,kind,n):
  super().__init__(); self.kind=kind
  if kind=='MLP': self.net=nn.Sequential(nn.Linear(n,64),nn.ReLU(),nn.Dropout(.2),nn.Linear(64,32),nn.ReLU(),nn.Linear(32,1))
  else: self.rnn=nn.LSTM(n,64,batch_first=True) if kind=='LSTM' else nn.GRU(n,64,batch_first=True); self.net=nn.Sequential(nn.Dropout(.2),nn.Linear(64,32),nn.ReLU(),nn.Linear(32,1))
 def forward(self,x):
  if self.kind!='MLP':x=self.rnn(x)[0][:,-1,:]
  return self.net(x).squeeze(-1)
def forecast():
 d=pd.read_csv(O/'shift_series.csv',parse_dates=['date']); order={'Night':0,'Morning':1,'Evening':2};d['shift_no']=d['shift'].map(order);d=d.sort_values(['borough','date','shift_no']).reset_index(drop=True); boroughs=sorted(d.borough.unique());stats=d[d.split=='train'].groupby('borough').calls.agg(['mean','std']); mu=d.borough.map(stats['mean']).to_numpy(); sd=d.borough.map(stats['std']).clip(lower=1).to_numpy(); z=(d.calls.to_numpy()-mu)/sd; cal=np.column_stack([np.eye(3)[d.shift_no],np.eye(7)[d.date.dt.dayofweek],np.sin(2*np.pi*d.date.dt.month/12),np.cos(2*np.pi*d.date.dt.month/12),np.eye(5)[d.borough.map({b:i for i,b in enumerate(boroughs)})]]).astype('float32'); rows=np.concatenate([g.index.to_numpy()[21:] for _,g in d.groupby('borough',sort=False)]); 
 def inp(i,history):
  h=np.asarray(history,dtype='float32'); return np.concatenate([h[[-1,-2,-3,-6,-21]], [h[-3:].mean(),h.mean(),h.std(ddof=1)],cal[i]]).astype('float32'),np.column_stack([h,cal[i-20:i+1]]).astype('float32')
 tmp=[inp(i,z[i-21:i]) for i in rows]; X=np.stack([x[0] for x in tmp]);S=np.stack([x[1] for x in tmp]);y=z[rows].astype('float32'); meta=d.loc[rows,['date','borough','shift','split','calls']].reset_index(drop=True).rename(columns={'calls':'actual'}); tr=meta.split.eq('train').to_numpy();va=meta.split.eq('valid').to_numpy();te=meta.split.eq('test').to_numpy(); base=d[d.split=='train'].assign(dow=lambda f:f.date.dt.dayofweek).groupby(['borough','dow','shift']).calls.mean().to_dict(); baseline=lambda i:base[(d.borough[i],d.date[i].dayofweek,d['shift'][i])]; meta['Baseline']=[baseline(i) for i in rows]; unscale=lambda p:np.maximum(0,p*sd[rows]+mu[rows]); knns={k:KNeighborsRegressor(n_neighbors=k,n_jobs=2).fit(X[tr],y[tr]) for k in [3,7,15,31,61]}; k=min(knns,key=lambda k:mean_absolute_error(meta.actual[va],unscale(knns[k].predict(X))[va])); knn=knns[k]; meta['KNN']=unscale(knn.predict(X));joblib.dump(knn,M/'forecast_knn.joblib'); nets={}; histories={};
 for kind in ['MLP','LSTM','GRU']:
  V=X if kind=='MLP' else S; v=torch.tensor(V); yy=torch.tensor(y); net=Net(kind,V.shape[-1]); opt=torch.optim.Adam(net.parameters(),lr=.001); loss=nn.MSELoss(); idx=np.flatnonzero(tr); best=float('inf'); patience=0; hist=[]; start=time.time()
  for e in range(45):
   net.train(); rng=np.random.default_rng(seed+e); rng.shuffle(idx)
   for b in np.array_split(idx,max(1,len(idx)//256)):
    opt.zero_grad(); l=loss(net(v[b]),yy[b]);l.backward();opt.step()
   net.eval()
   with torch.no_grad(): tl=loss(net(v[tr]),yy[tr]).item();vl=loss(net(v[va]),yy[va]).item()
   hist.append({'epoch':e+1,'train':tl,'valid':vl});
   if vl<best-1e-6:best=vl; weights={k:t.detach().clone() for k,t in net.state_dict().items()};patience=0
   else:patience+=1
   if patience>=8:break
  net.load_state_dict(weights);net.eval();nets[kind]=net;histories[kind]=hist;torch.save({'kind':kind,'input_size':V.shape[-1],'state_dict':net.state_dict()},M/f'forecast_{kind.lower()}.pt');
  with torch.no_grad():meta[kind]=unscale(net(v).numpy());
  print('forecast',kind,len(hist),round(time.time()-start,1),flush=True)
 names=['Baseline','KNN','MLP','LSTM','GRU']; scores=[]
 for s in ['train','valid','test']:
  m=meta[meta.split==s]
  for k2 in names:
   e=m.actual-m[k2];scores.append(dict(split=s,model=k2,MAE=float(abs(e).mean()),RMSE=float(np.sqrt((e**2).mean())),WAPE=float(abs(e).sum()/m.actual.sum()*100)))
 best=min([x for x in scores if x['split']=='valid'],key=lambda x:x['MAE'])['model'];meta.to_csv(O/'forecast_predictions.csv',index=False);write('forecast_results.json',{'selected':best,'selection':'Minimum validation MAE; rolling one-shift-ahead using observed previous shifts','metrics':scores,'history':histories,'best_k':k,'input_mlp':X.shape[-1],'input_sequence':list(S.shape[1:]),'epochs_max':45,'batch_approx':256,'split_counts':{s:int(meta.split.eq(s).sum()) for s in ['train','valid','test']},'scaler':stats.reset_index().to_dict('records')});
 # Recursive day-ahead: no actual values from the target day used in planning.
 day=[]
 for b in boroughs:
  for day_date,g in d[(d.borough==b)&(d.split=='test')].groupby('date'):
   inds=g.index.to_list(); first=inds[0];
   for name in names:
    h=list(z[first-21:first]);
    for i in inds:
     x,s=inp(i,h[-21:]);
     if name=='Baseline':p=baseline(i)
     elif name=='KNN':p=float(knn.predict(x[None])[0]*sd[i]+mu[i])
     else:
      with torch.no_grad():p=float(nets[name](torch.tensor((x if name=='MLP' else s)[None])).item()*sd[i]+mu[i])
     p=max(0,p);h.append((p-mu[i])/sd[i]);day.append({'date':str(day_date.date()),'borough':b,'shift':d['shift'][i],'model':name,'predicted':p,'actual':int(d.calls[i])})
 pd.DataFrame(day).to_csv(O/'day_ahead_forecasts.csv',index=False); print('day ahead done',flush=True)
 # KNN over-capacity: training-only group means * 1.15; tune k and threshold on validation.
 caps=d[d.split=='train'].groupby(['borough','shift']).calls.mean()*1.15; cap=np.array([caps[(d.borough[i],d['shift'][i])] for i in rows]); over=(meta.actual.to_numpy()>cap).astype(int); opts=[]
 for kk in [7,15,31,61]:
  cl=KNeighborsClassifier(n_neighbors=kk,n_jobs=2).fit(X[tr],over[tr]); prob=cl.predict_proba(X[va])[:,1]
  for th in [.15,.25,.35,.5]:opts.append((f1_score(over[va],prob>=th,zero_division=0),kk,th))
 _,kk,th=max(opts);cl=KNeighborsClassifier(n_neighbors=kk,n_jobs=2).fit(X[tr],over[tr]);p=cl.predict_proba(X[te])[:,1];write('knn_overload.json',{'k':kk,'threshold':th,'test_f1':f1_score(over[te],p>=th,zero_division=0),'test_confusion':confusion_matrix(over[te],p>=th,labels=[0,1]).tolist(),'test_positive':int(over[te].sum()),'test_n':int(te.sum()),'capacity':'1.15 × training mean calls per borough-shift (simulated)'});joblib.dump(cl,M/'overload_knn.joblib')
if __name__=='__main__':
 import sys
 if 'ml' in sys.argv:ml()
 else:forecast()
