#!/bin/sh
# Read-only gettext diagnostic for CinnaMetrics development builds.
set -eu
applet=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
domain=cinnametrics@mykesarria
version=$(python3 - "$applet/metadata.json" <<'PY'
import json,sys
print(json.load(open(sys.argv[1],encoding='utf-8')).get('version','dev'))
PY
)
runtime_domain="$domain"
user_locale="${XDG_DATA_HOME:-$HOME/.local/share}/locale"
printf '%s\n' 'CinnaMetrics gettext diagnostic'
printf 'Version=%s\n' "$version"
printf 'LANG=%s\n' "${LANG:-unset}"
printf 'LC_MESSAGES=%s\n' "${LC_MESSAGES:-unset}"
printf 'LANGUAGE=%s\n' "${LANGUAGE:-unset}"
printf 'Applet=%s\n' "$applet"
printf 'Runtime domain=%s\n' "$runtime_domain"
printf 'Settings domain=%s\n' "$domain"
printf 'Runtime catalog root=%s\n' "$user_locale"
printf 'External-process catalog root=%s\n' "$user_locale"
python3 - "$applet" "$user_locale" "$domain" "$runtime_domain" <<'PY'
import gettext, hashlib, locale, os, sys
applet, user_root, domain, runtime_domain = sys.argv[1:]
print('Python locale=%s' % (locale.setlocale(locale.LC_MESSAGES, None),))
langs=[]
for raw in [os.environ.get('LANGUAGE',''), os.environ.get('LC_ALL',''), os.environ.get('LC_MESSAGES',''), os.environ.get('LANG','')]:
    for item in raw.split(':'):
        item=item.strip()
        if not item: continue
        normalized=item.split('.')[0].split('@')[0]
        for candidate in (item, normalized, normalized.split('_')[0]):
            if candidate and candidate not in langs: langs.append(candidate)
print('Candidates=' + ', '.join(langs or ['(none)']))

def sha(path):
    try: return hashlib.sha256(open(path,'rb').read()).hexdigest()[:16]
    except OSError: return '-'
for lang in langs:
    bundled=os.path.join(applet,'locale',lang,'LC_MESSAGES',domain+'.mo')
    runtime=os.path.join(applet,'locale',lang,'LC_MESSAGES',runtime_domain+'.mo')
    user=os.path.join(user_root,lang,'LC_MESSAGES',domain+'.mo')
    if os.path.isfile(bundled) or os.path.isfile(user) or os.path.isfile(runtime):
        print('%s bundled=%s runtime=%s user=%s settings-match=%s' % (
            lang,sha(bundled),sha(runtime),sha(user),
            os.path.isfile(bundled) and os.path.isfile(user) and sha(bundled)==sha(user)))

sources=('PROCESSOR','More CPU readings','MEMORY','STORAGE','NETWORK','Panel defaults','Default icons','Default indicator precision','Clean - whole temperatures and percentages','Advanced','Data collection')
def show(label, root, selected_domain):
    tr=gettext.translation(selected_domain, localedir=root, languages=langs or None, fallback=True)
    print(label + ':')
    for source in sources: print('  %s => %s' % (source, tr.gettext(source)))
try:
    show('Applet runtime', user_root, runtime_domain)
    show('Bundled settings catalog', os.path.join(applet,'locale'), domain)
    show('Installed Cinnamon Settings catalog', user_root, domain)
except Exception as exc:
    print('translation error: %s' % exc)
PY
