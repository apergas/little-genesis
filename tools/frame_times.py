import sys,subprocess,xml.etree.ElementTree as ET
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
trace=sys.argv[1];skip=float(sys.argv[2]) if len(sys.argv)>2 else 0
def rows(t):
    x=subprocess.run(['xcrun','xctrace','export','--input',trace,'--xpath',f'/trace-toc/run/data/table[@schema="{t}"]'],capture_output=True).stdout
    r=ET.fromstring(x);ids={e.get('id'):e for e in r.iter() if e.get('id')}
    cols=[c.findtext('mnemonic') for c in r.find('.//schema').findall('col')]
    return [dict(zip(cols,[ids[e.get('ref')] if e.get('ref') else e for e in row])) for row in r.iter('row')]
def stat(v):
    v=sorted(v);n=len(v);q=lambda p:v[min(n-1,int(p*n))]
    return f'n={n} mean={sum(v)/n:.2f} p50={q(.5):.2f} p95={q(.95):.2f} p99={q(.99):.2f} max={v[-1]:.2f}'
P='metal-perf-overview-'
T=[P+'layer-per-frame-metric',P+'layer-per-frame-interval-metric',P+'process-metric','device-thermal-state-intervals']
with ThreadPoolExecutor(4) as ex: A,B,C,D=ex.map(rows,T)
def after(rs):
    t0=min(int(r['start'].text) for r in rs) if rs else 0
    return [r for r in rs if int(r['start'].text)>=t0+skip*1e9]
for title,rs,val in (('PER FRAME',after(A),lambda r:float(r['metric-value'].text)),('INTERVALS ms',after(B),lambda r:int(r['duration'].text)/1e6)):
    g=defaultdict(list)
    for r in rs:g[r['name'].get('fmt')].append(val(r))
    print('##',title)
    for k,v in g.items():print(f'{k:36}',stat(v))
f=[int(r['duration'].text)/1e6 for r in after(A) if r['name'].get('fmt')=='FPS']
if f:print('## FRAME ms',stat(f),'>17.5ms:',sum(x>17.5 for x in f),'>34ms:',sum(x>34 for x in f),'seconds',round(sum(f)/1000,1))
print('## PROCESS');[print(r['name'].get('fmt'),r['label'].get('fmt')) for r in C[-9:]]
print('## THERMAL',[r['thermal-state'].get('fmt') for r in D])
