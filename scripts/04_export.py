from pathlib import Path
import pandas as pd,numpy as np,json,joblib
R=Path(__file__).resolve().parents[1];O=R/'outputs';M=R/'models'; F=R/'frontend'
load=lambda n:json.loads((O/n).read_text()); rows=lambda n:pd.read_csv(O/n).to_dict('records')
s=pd.read_csv(O/'shift_series.csv');s['month']=s.date.str[:7];f=pd.read_csv(O/'forecast_predictions.csv');t=f[f.split=='test']; orig=R/'originals/rawan_ML/reports';p=joblib.load(M/'initial_preprocessor.joblib');mod=joblib.load(M/'initial_lightgbm.joblib');n=p.named_transformers_['num'];cat=p.named_transformers_['cat'];
def tree(x):
 if 'leaf_value' in x:return x['leaf_value']
 assert x['decision_type']=='<='
 return [x['split_feature'],float(x['threshold']),x['default_left'],x['missing_type']=='Zero',tree(x['left_child']),tree(x['right_child'])]
model={'trees':[tree(x['tree_structure']) for x in mod.booster_.dump_model()['tree_info']],'mean':n.named_steps['standardscaler'].mean_.tolist(),'scale':n.named_steps['standardscaler'].scale_.tolist(),'median':n.named_steps['simpleimputer'].statistics_.tolist(),'categories':[x.tolist() for x in cat.categories_]}
# Ground model export against Python probabilities for 12 records
sample=pd.read_csv(O/'ml_sample.csv.gz').sample(12,random_state=42);sample['dow']=pd.to_datetime(sample.date).dt.dayofweek;sample['month']=pd.to_datetime(sample.date).dt.month;sample['severity']=pd.to_numeric(sample.INITIAL_SEVERITY_LEVEL_CODE,errors='coerce');sample['severity']=sample.severity.where(sample.severity.between(1,8));cols=['hour','dow','month','severity','borough','INITIAL_CALL_TYPE'];sample=sample[cols]; probs=mod.predict_proba(p.transform(sample))[:,1];cases=[{'input':r,'expected':float(v)} for r,v in zip(sample.to_dict('records'),probs)]
D={'audit':load('audit.json'),'copies_match':load('audit_comparison.json')['selected_columns_multiset_match'],'ml':load('ml_results.json'),'original_ml':{'validation':json.loads((orig/'metrics_val.json').read_text()),'test':json.loads((orig/'final/final_metrics.json').read_text())},'forecast':load('forecast_results.json'),'knn':load('knn_overload.json'),'risk':rows('risk_groups.csv'),'or':rows('or_comparison.csv'),'detail':rows('or_detail.csv'),'sens':rows('or_sensitivity.csv'),'backtest':rows('forecast_to_or.csv'),'daily':rows('or_day_allocations.csv'),'monthly':s.groupby('month').calls.sum().to_dict(),'boroughs':s.groupby('borough').calls.sum().to_dict(),'trend':t.groupby('borough').tail(90).to_dict('records'),'train_calls':{b+'|'+sh:g.calls.tolist() for (b,sh),g in s[s.split=='train'].groupby(['borough','shift'])},'model':model,'cases':cases}
(F/'data.js').write_text('const RESQ='+json.dumps(D,allow_nan=False,separators=(',',':'))+';\n')
print('data.js', (F/'data.js').stat().st_size)
