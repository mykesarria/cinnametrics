"""CinnaMetrics soak monitor: python3 scripts/soak-monitor.py <out.csv> <interval_s> <total_s>
Samples Cinnamon RSS/CPU, applet/menu/stage actor counts, snapshot age and CRITICAL log lines."""
import sys, time, json, subprocess, ast, os, csv
out, interval, total = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
JS = r"""(function(){const a=imports.ui.appletManager.getRunningInstancesForUuid('cinnametrics@mykesarria')[0];
if(!a) return JSON.stringify({missing:true});
let n=0;(function w(x){n++;x.get_children().forEach(w);})(a.actor);
let m=0;(function w(x){m++;x.get_children().forEach(w);})(a.metricsMenu.menu.actor);
let s=0;(function w(x){s++;x.get_children().forEach(w);})(global.stage);
const snap=a.latestSnapshot;
return JSON.stringify({appletActors:n,menuActors:m,stageActors:s,snapTs:snap?snap.timestamp:null,
 cells:(a.panelView.cells||[]).length,rows:a.metricsMenu.rows?(a.metricsMenu.rows.size??Object.keys(a.metricsMenu.rows).length):null});})()"""
def ev():
    r = subprocess.run(['gdbus','call','--session','--dest','org.Cinnamon','--object-path','/org/Cinnamon','--method','org.Cinnamon.Eval',JS],capture_output=True,text=True,timeout=20).stdout.strip()
    ok, body = r[1:].split(',',1); v = ast.literal_eval(body.strip()[:-1].strip()); v = json.loads(v)
    return json.loads(v) if isinstance(v, str) else v
def pid():
    for d in os.listdir('/proc'):
        if d.isdigit():
            try:
                if open(f'/proc/{d}/comm').read().strip() == 'cinnamon' and os.stat(f'/proc/{d}').st_uid == os.getuid(): return int(d)
            except OSError: pass
    raise RuntimeError('cinnamon not running')
def proc(p):
    rss = next(int(l.split()[1]) for l in open(f'/proc/{p}/status') if l.startswith('VmRSS'))
    f = open(f'/proc/{p}/stat').read().rsplit(')',1)[1].split(); cpu = (int(f[11])+int(f[12]))/os.sysconf('SC_CLK_TCK')
    return rss, cpu
def crit():
    try: return sum('CRITICAL' in l for l in open(os.path.expanduser('~/.xsession-errors'),errors='replace'))
    except OSError: return -1
fields=['time','pid','rssKiB','cpuSec','critical','appletActors','menuActors','stageActors','cells','rows','snapAgeS','error']
new = not os.path.exists(out)
with open(out,'a',newline='') as fh:
    w = csv.DictWriter(fh, fields)
    if new: w.writeheader()
    end = time.time()+total
    while True:
        row = {'time': time.strftime('%Y-%m-%d %H:%M:%S')}
        try:
            p = pid(); row['pid']=p; row['rssKiB'], row['cpuSec'] = proc(p); row['critical']=crit()
            d = ev()
            for k in ('appletActors','menuActors','stageActors','cells','rows'): row[k]=d.get(k)
            ts = d.get('snapTs'); row['snapAgeS'] = round(time.clock_gettime(time.CLOCK_MONOTONIC)-ts,1) if ts else ''
            if d.get('missing'): row['error']='applet missing'
        except Exception as e: row['error']=repr(e)[:120]
        w.writerow(row); fh.flush()
        if time.time() >= end: break
        time.sleep(interval)
