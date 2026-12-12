from pathlib import Path
import pandas as pd,json,matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np
R=Path(__file__).resolve().parents[1]; O=R/'outputs'; F=R/'docs/figures'; F.mkdir(exist_ok=True)
plt.rcParams.update({'figure.facecolor':'#0b1220','axes.facecolor':'#111c2e','axes.edgecolor':'#34465b','axes.labelcolor':'#dce6f4','text.color':'#f5f7fc','xtick.color':'#aabbd0','ytick.color':'#aabbd0','grid.color':'#2b3b50','font.size':11,'axes.titleweight':'bold','legend.facecolor':'#111c2e','legend.labelcolor':'#dce6f4'})
cols=['#94a3b8','#38bdf8','#a78bfa','#f472b6','#34d399','#fb923c']
def finish(name):plt.tight_layout();plt.savefig(F/(name+'.png'),dpi=180,bbox_inches='tight');plt.close()
f=json.loads((O/'forecast_results.json').read_text());fig,ax=plt.subplots(figsize=(10,5));d=pd.DataFrame(f['metrics']);d=d[d.split=='test'];ax.bar(d.model,d.MAE,color=cols[:len(d)]);ax.set(title='Forecast benchmark | held-out MAE',ylabel='Calls per borough-shift');ax.bar_label(ax.containers[0],fmt='%.2f',padding=3);ax.set_ylim(0,max(d.MAE)*1.2);finish('01_forecast_mae')
for k,h in f['history'].items():
 fig,ax=plt.subplots(figsize=(10,5));ax.plot([r['epoch'] for r in h],[r['train'] for r in h],label='Training',color=cols[1]);ax.plot([r['epoch'] for r in h],[r['valid'] for r in h],label='Validation',color=cols[3]);ax.set(title=k+' | actual training history',xlabel='Epoch',ylabel='Scaled MSE');ax.legend();ax.grid(alpha=.35);finish('02_loss_'+k.lower())
m=json.loads((O/'ml_results.json').read_text());fig,ax=plt.subplots(figsize=(9,6));
for i,(n,v) in enumerate(m['models'].items()):ax.plot(v['roc'][0],v['roc'][1],label=f"{n}: {v['test']['roc_auc']:.3f}",color=cols[i]);
ax.plot([0,1],[0,1],ls='--',color=cols[0]);ax.set(title='Initial-call ML | held-out ROC',xlabel='False positive rate',ylabel='True positive rate');ax.legend();finish('03_roc')
s=pd.read_csv(O/'or_sensitivity.csv');fig,ax=plt.subplots(figsize=(10,5));
for i,(k,d) in enumerate(s[s.scenario.eq('Normal')].groupby('method')):ax.plot(d.fleet,d.weighted_shortage,label=k,marker='o',color=cols[i]);
ax.set(title='Fleet sensitivity | normal demand',xlabel='Daily ambulance-shift budget',ylabel='Risk-weighted unmet calls');ax.legend();ax.grid(alpha=.35);finish('04_fleet_sensitivity')
d=pd.read_csv(O/'forecast_to_or.csv').sort_values('coverage');fig,ax=plt.subplots(figsize=(10,5));ax.barh(d.model,d.coverage,color=cols);ax.set(title='Forecast-to-MILP | 110 test days',xlabel='Modeled coverage (%)',xlim=(0,100));ax.bar_label(ax.containers[0],fmt='%.2f%%',padding=3);finish('05_forecast_to_or')
