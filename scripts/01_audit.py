import pandas as pd,numpy as np,json,sys,hashlib
from pathlib import Path
from collections import Counter
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'outputs'
cols=['INCIDENT_ID','INCIDENT_DATETIME','BOROUGH','INITIAL_CALL_TYPE','INITIAL_SEVERITY_LEVEL_CODE','VALID_INCIDENT_RSPNS_TIME_INDC','INCIDENT_RESPONSE_SECONDS_QY','DISPATCH_RESPONSE_SECONDS_QY','VALID_DISPATCH_RSPNS_TIME_INDC']
bor=['BRONX','BROOKLYN','MANHATTAN','QUEENS','STATEN ISLAND']; splits=['train','valid','test']; bounds=pd.Timestamp('2025-05-26'),pd.Timestamp('2025-09-13') # adjusted below by 70/85% calendar
D=pd.date_range('2024-01-01','2025-12-31'); bounds=(D[int(len(D)*.7)-1],D[int(len(D)*.85)-1]); print(bounds,flush=True)
def scan(path,save):
 counts=Counter(); agg=[]; ml=[]; seen=set(); hashes=0; h2=0; min_date=None; max_date=None; missing=Counter(); calls=Counter()
 for ix,d in enumerate(pd.read_csv(path,usecols=cols,dtype=str,chunksize=200000)):
  counts['raw_rows']+=len(d); missing.update(d.isna().sum().to_dict()); hv=pd.util.hash_pandas_object(d,index=False).to_numpy(dtype=np.uint64); hashes=(hashes+int(hv.sum(dtype=np.uint64)))%(2**64); h2=(h2+int((hv*hv).sum(dtype=np.uint64)))%(2**64)
  dt=pd.to_datetime(d.INCIDENT_DATETIME,format='%m/%d/%Y %I:%M:%S %p',errors='coerce'); d['date']=dt.dt.normalize(); d['hour']=dt.dt.hour; d['borough']=d.BOROUGH.str.strip().str.upper().replace({'RICHMOND / STATEN ISLAND':'STATEN ISLAND'}); counts['bad_timestamp']+=int(dt.isna().sum()); counts['outside_period']+=int((dt.notna()&~dt.between('2024-01-01','2025-12-31 23:59:59')).sum()); counts['invalid_borough']+=int((~d.borough.isin(bor)).sum()); d=d[dt.notna() & (dt>=D[0]) & (dt<D[-1]+pd.Timedelta(days=1)) & d.borough.isin(bor)].copy(); before=len(d); d=d[d.INCIDENT_ID.notna()].drop_duplicates('INCIDENT_ID'); d=d[~d.INCIDENT_ID.isin(seen)].copy(); seen.update(d.INCIDENT_ID); counts['missing_or_duplicate_id']+=before-len(d); counts['demand_rows']+=len(d); d['shift']=np.select([d.hour<8,d.hour<16],['Night','Morning'],default='Evening'); rt=pd.to_numeric(d.INCIDENT_RESPONSE_SECONDS_QY.str.replace(',','',regex=False),errors='coerce'); valid=d.VALID_INCIDENT_RSPNS_TIME_INDC.str.strip().eq('Y') & rt.gt(0) & rt.le(14400); d['valid']=valid.astype(int); d['delayed']=(valid & rt.gt(600)).astype(int); d['response']=rt.where(valid); counts['valid_response']+=int(valid.sum()); counts['delayed']+=int(d.delayed.sum()); calls.update(d.INITIAL_CALL_TYPE.fillna('Unknown').value_counts().to_dict()); agg.append(d.groupby(['date','borough','shift']).agg(calls=('valid','size'),valid=('valid','sum'),delayed=('delayed','sum'),response_sum=('response','sum')).reset_index());
  if save:
   # deterministic ~12.5% incident ID hash sample, identical across runs; no use of outcome in sampling
   ids=pd.util.hash_pandas_object(d.INCIDENT_ID,index=False).to_numpy(dtype=np.uint64); s=d.loc[valid & ((ids%8)==0),['date','hour','borough','INITIAL_CALL_TYPE','INITIAL_SEVERITY_LEVEL_CODE','delayed']].copy(); ml.append(s)
  if ix%5==0:print(Path(path).name,ix,counts['raw_rows'],flush=True)
 a=pd.concat(agg).groupby(['date','borough','shift']).sum(); grid=pd.MultiIndex.from_product([D,bor,['Night','Morning','Evening']],names=['date','borough','shift']); a=a.reindex(grid,fill_value=0).reset_index(); a['split']=np.select([a.date<=bounds[0],a.date<=bounds[1]],['train','valid'],default='test'); a['delay_rate']=a.delayed/a.valid.replace(0,np.nan); a['avg_response_sec']=a.response_sum/a.valid.replace(0,np.nan); audit=dict(counts,selected_column_hash_sum=str(hashes),selected_column_hash_square_sum=str(h2),missing=dict(missing),zero_demand_cells=int((a.calls==0).sum()),train_end=str(bounds[0].date()),valid_end=str(bounds[1].date()),date_start=str(D[0].date()),date_end=str(D[-1].date()),top_call_types=calls.most_common(12));
 if save:
  a.to_csv(OUT/'shift_series.csv',index=False); pd.concat(ml).to_csv(OUT/'ml_sample.csv.gz',index=False,compression='gzip');
 return audit
if __name__=='__main__':
 a=scan(sys.argv[1],True); (OUT/'audit.json').write_text(json.dumps(a,indent=2)); print(a,flush=True)
 if len(sys.argv)>2:
  b=scan(sys.argv[2],False); (OUT/'audit_comparison.json').write_text(json.dumps({'canonical':a,'second_copy':b,'selected_columns_multiset_match':all(a[k]==b[k] for k in ['raw_rows','selected_column_hash_sum','selected_column_hash_square_sum'])},indent=2)); print('comparison complete',flush=True)
