"""Portable inference from the exact original R/Keras weights, not a retrained model.
The R feature code is reproduced from R/common/features.R. Historical replay only.
"""
from pathlib import Path
from functools import lru_cache
import io, zipfile
import numpy as np
import pandas as pd
import h5py
from scipy.special import expit
from scipy.stats import nbinom, poisson
R=Path(__file__).resolve().parents[1]/'r_artifacts'
AREAS=['BRONX','BROOKLYN','MANHATTAN','QUEENS','STATEN ISLAND']
SHIFTS=['Night','Morning','Evening']
LAGS=[1,2,3,6,21]
@lru_cache
def data():
    df=pd.read_csv(R/'processed/model_table.csv',parse_dates=['date']); df['slot']=df.date+pd.to_timedelta((df.shift_no-1)*8,unit='h'); df=df.sort_values(['borough','slot']); return df
@lru_cache
def scaler(): return data().query("split=='train'").groupby('borough').calls.agg(['mean','std'])
@lru_cache
def weights(model):
    with zipfile.ZipFile(R/f'outputs/models/{model}.keras') as z, h5py.File(io.BytesIO(z.read('model.weights.h5'))) as f:
        def get(layer,i): return f[f'layers/{layer}/vars/{i}'][()].astype(np.float32)
        if model=='MLP':return [(get(l,0),get(l,1)) for l in ['dense','dense_1','dense_2']]
        return (tuple(get('lstm/cell',i) for i in range(3)),[(get(l,0),get(l,1)) for l in ['dense','dense_1']])
def calendar(t):
    return [float(t.hour//8==i) for i in range(3)]+[float(t.weekday()==i) for i in range(7)]+[np.sin(2*np.pi*t.month/12),np.cos(2*np.pi*t.month/12)]
def compute(model, hist, times, area, target):
    mu,sigma=scaler().loc[area,['mean','std']]; sigma=max(sigma,1); hist=np.asarray(hist,dtype=float); bor=[float(area==a) for a in AREAS]
    if len(hist)!=21: raise ValueError('21 preceding shifts required')
    if model=='MLP':
        x=np.array([(hist[-i]-mu)/sigma for i in LAGS]+[(hist[-3:].mean()-mu)/sigma,(hist.mean()-mu)/sigma,hist.std(ddof=1)/sigma]+calendar(target)+bor,dtype=np.float32)
        layers=weights(model)
    else:
        x=np.array([[(v-mu)/sigma]+calendar(t+pd.Timedelta(hours=8))+bor for v,t in zip(hist,times)],dtype=np.float32)
        (k,r,b),layers=weights(model); h=np.zeros(64,np.float32); c=h.copy()
        for a in x:
            i,f,g,o=np.split(a@k+h@r+b,4); c=expit(f)*c+expit(i)*np.tanh(g); h=expit(o)*np.tanh(c)
        x=h
    for j,(k,b) in enumerate(layers):
        x=x@k+b
        if j<len(layers)-1:x=np.maximum(x,0)
    return max(0,float(x.item()*sigma+mu))
@lru_cache
def risk_fit():
    p=pd.read_csv(R/'outputs/tables/07_predictions_all.csv'); p=p[p.split=='valid']; out={}
    for a,g in p.groupby('borough'):
        mu=g.LSTM.to_numpy(); y=g.actual.to_numpy(); extra=np.sum((y-mu)**2-mu);out[a]=float(np.sum(mu**2)/extra) if extra>0 else None
    return out
@lru_cache
def capacities():return pd.read_csv(R/'outputs/tables/05_capacity_assumption.csv').set_index(['borough','shift']).capacity.to_dict()
def forecast(target,model='LSTM'):
    t=pd.Timestamp(target)
    if t.tz is not None or t.hour not in [0,8,16] or t.minute or t.second or t.microsecond:raise ValueError('Use a naive local shift start: 00:00, 08:00, 16:00')
    if t<pd.Timestamp('2025-09-13') or t>pd.Timestamp('2026-01-01'):raise ValueError('Supported replay: 2025-09-13 through 2026-01-01 Night')
    shift=SHIFTS[t.hour//8]; rows=[]
    for a in AREAS:
        h=data(); h=h[(h.borough==a)&(h.slot<t)].tail(21); expected=pd.date_range(end=t-pd.Timedelta(hours=8),periods=21,freq='8h')
        if len(h)!=21 or not np.array_equal(h.slot.to_numpy(),expected.to_numpy()):raise ValueError('Incomplete history')
        v=compute(model,h.calls.to_numpy(),h.slot.tolist(),a,t); cap=int(capacities()[a,shift]); size=risk_fit()[a]; # LSTM-only validation fit
        prob=float(nbinom.sf(cap,min(size,1e7),min(size,1e7)/(min(size,1e7)+max(v,.01)))) if size is not None else float(poisson.sf(cap,max(v,.01)))
        rows.append(dict(borough=a,shift=shift,forecast_calls=v,reference_capacity=cap,p_over_capacity=prob if model=='LSTM' else None))
    return rows
