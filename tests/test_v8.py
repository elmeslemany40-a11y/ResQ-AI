import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from backend.main import app
from backend import r_engine as r
from fastapi.testclient import TestClient
import pandas as pd,numpy as np,json
from scipy.special import expit
c=TestClient(app)
checks={}
p=pd.read_csv(r.R/'outputs/tables/07_predictions_all.csv'); p=p[p.split=='test']; errors={}
for model in ['MLP','LSTM']:
    e=[]
    for area,g in r.data().groupby('borough'):
        g=g.reset_index(drop=True); ref=p[p.borough==area].set_index(['date','shift']);
        for i,row in g[g.split=='test'].iterrows():
            h=g.iloc[i-21:i]; pred=r.compute(model,h.calls,h.slot,area,row.slot); e.append(abs(pred-ref.loc[(str(row.date.date()),row['shift']),model]))
    errors[model]={'rows':len(e),'max_abs_error_calls':max(e),'mean_abs_error_calls':float(np.mean(e))};assert max(e)<0.001,errors
checks['saved_weight_parity']=errors
opts=c.get('/api/options').json(); ty='SICK' if 'SICK' in opts['call_types'] else opts['call_types'][0]; scenarios=[]
for t,f,cap,surge in [('2025-12-31T10:00',120,10,0),('2025-12-31T10:00',90,10,0),('2025-09-13T00:00',15,5,80),('2026-01-01T00:00',160,20,0),('2025-12-12T16:00',90,10,40)]:
    req={'incident':{'time':t,'severity':3,'borough':'BRONX','call_type':ty},'fleet':f,'capacity':cap,'surge':surge}; resp=c.post('/api/scenario',json=req);assert resp.status_code==200,resp.text; d=resp.json(); assert len(d['forecast'])==5; assert abs(expit(d['incident']['total_margin'])-d['incident']['score'])<1e-9
    for m in d['methods']:
        assert sum(a['units'] for a in m['allocation'])<=f;assert all(3<=a['units']<=60 for a in m['allocation']);assert abs(sum(a['shortage'] for a in m['allocation'])-m['shortage'])<1e-6;assert all(abs(a['demand']-q['forecast_calls']*(1+surge/100))<1e-8 for a,q in zip(m['allocation'],d['forecast']))
    assert d['methods'][-2]['objective']<=d['methods'][0]['objective']+1e-6
    balanced=d['methods'][-1]; assert balanced['method']=='Balanced MILP'
    assert balanced['minimum_borough_coverage']>=max(m['minimum_borough_coverage'] for m in d['methods'][:-1])-1e-6
    assert abs(balanced['minimum_borough_coverage']-balanced['optimal_equity_floor'])<1e-6
    scenarios.append({'time':t,'fleet':f,'capacity':cap,'surge':surge,'status':'pass','coverage':d['methods'][-1]['coverage'],'min_coverage':balanced['minimum_borough_coverage'],'weighted_min_coverage':d['methods'][-2]['minimum_borough_coverage']})
    if len(scenarios)==1:(Path(__file__).resolve().parents[1]/'outputs/v8_example_scenario.json').write_text(json.dumps(d,indent=2))
checks['scenario_tests']=scenarios
for t,f in [('2024-01-01T10:00',120),('2026-01-02T10:00',120),('2025-12-31T10:00',14)]:
    rr=c.post('/api/scenario',json={'incident':{'time':t,'severity':3,'borough':'BRONX','call_type':ty},'fleet':f});assert rr.status_code==422,rr.text
checks['invalid_requests']='3 rejected with HTTP 422'
checks['diagnostics']=c.get('/api/diagnostics').json(); assert all(v['status']=='pass' for v in checks['diagnostics']['checks'].values())
assert c.get('/api/r/results').json()['selected']=='LSTM'; assert c.get('/research/r/models/LSTM.keras').status_code==200
print(json.dumps(checks,indent=2)); (Path(__file__).resolve().parents[1]/'outputs/v8_verification.json').write_text(json.dumps(checks,indent=2))
