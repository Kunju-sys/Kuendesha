import re, json, sys
src = open(sys.argv[1], encoding='utf-8').read().split('\n')
mods = []; cur = None; buf = None
def flush():
    global buf
    if buf and cur is not None:
        t = ' '.join(buf).strip()
        m = re.match(r'([^:]+):\s*(.*)', t)
        cur['topics'].append({'title': m.group(1).strip(), 'body': m.group(2).strip()})
    buf = None
for line in src:
    s = line.strip()
    if s.startswith('ZOEZI'):
        flush(); break
    m = re.match(r'MODULI (\d+) (.+)', s)
    if m:
        flush(); cur = {'n': int(m.group(1)), 'title': m.group(2).strip().title(), 'topics': []}; mods.append(cur); continue
    if cur is None: continue
    m = re.match(r'Muda: Saa (\d+) • Mada Kuu: (.+)', s)
    if m: cur['hours'] = int(m.group(1)); cur['theme'] = m.group(2).strip(); continue
    if 'Mwongozo Rasmi' in s or 'KITABU CHA WANAFUNZI' in s or not s: 
        continue
    if s[0] in '•' or (ord(s[0]) > 0xe000):
        flush(); buf = [s[1:].strip()]
    elif buf is not None:
        buf.append(s)
flush()
json.dump(mods, sys.stdout, ensure_ascii=False, indent=1)
