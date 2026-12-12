"""Build the app's bundled content (assets/content/*.json) from the source books and question bank.

Usage (from the repo root):
  python3 tool/build_content.py <curriculum_dir> <questions_json>

- modules.json: the 16 modules of Kitabu cha Wanafunzi (Kiswahili text from the book, English
  translation from tool/kitabu_en.json) plus the Kanuni za Udereva chapters linked to each module.
- book.json: the chapters of Kanuni za Udereva V.2 (Kiswahili), cleaned into headings and paragraphs.
- questions.json: copy of the question bank. Only status == "approved" items reach learners.
"""
import json, re, sys, os, subprocess

cur_dir, qpath = sys.argv[1], sys.argv[2]
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', 'assets', 'content')
os.makedirs(out, exist_ok=True)

# --- Modules -------------------------------------------------------------
sw = json.loads(subprocess.check_output([sys.executable, '-I', os.path.join(here, 'parse_kitabu.py'),
                                         os.path.join(cur_dir, 'kitabu-cha-wanafunzi-moduli-1-16.txt')]))
en = json.load(open(os.path.join(here, 'kitabu_en.json'), encoding='utf-8'))
# Kanuni za Udereva chapter ids linked to each module (see book.json ids).
links = {1: ['1'], 2: ['2', '11', '12'], 3: ['6', '13'], 4: ['3', '4', '10'], 5: ['A'], 6: ['5', 'A'],
         7: ['A'], 8: ['13'], 9: ['13', '5'], 10: ['14', '5'], 11: ['5', '8'], 12: ['1', '9'],
         13: ['8'], 14: [], 15: ['13', '6'], 16: []}
practical = {8, 15}
mods = []
for s, e in zip(sw, en):
    title_sw = s['title'][0] + s['title'][1:].lower()
    mods.append({
        'id': s['n'], 'hours': s['hours'], 'practical': s['n'] in practical,
        'title': {'sw': title_sw, 'en': e['title']},
        'theme': {'sw': s['theme'], 'en': e['theme']},
        'topics': [{'title': {'sw': t['title'], 'en': te[0]}, 'body': {'sw': t['body'], 'en': te[1]}}
                   for t, te in zip(s['topics'], e['topics'])],
        'chapters': links[s['n']],
    })
json.dump({'source': 'Kitabu cha Wanafunzi: Mafunzo ya Udereva wa Awali (Saa 220, Moduli 1-16)',
           'modules': mods}, open(os.path.join(out, 'modules.json'), 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)

# --- Book chapters -------------------------------------------------------
lines = open(os.path.join(cur_dir, 'kanuni-za-udereva-v2.txt'), encoding='utf-8').read().replace('\r', '').split('\n')
starts = [('1', 'SURA YA KWANZA'), ('2', 'SURA YA PILI'), ('3', 'SURA YA TATU'), ('4', 'SURA YA NNE'),
          ('5', 'SURA YA TANO'), ('6', 'SURA YA SITA'), ('8', 'SURA YA NANE'),
          ('9', 'USALAMA WA ABIRIA NA MIZIGO'), ('10', 'SURA YA KUMI:'), ('11', 'SURA YA KUMI NA MOJA'),
          ('12', 'SURA YA KUMI NA MBILI'), ('13', 'SURA YA KUMI NA TATU'), ('14', 'SURA YA KUMI NA NNE'),
          ('A', 'TAARIFA ZA NYONGEZA')]
body_start = next(i for i, l in enumerate(lines) if i > 120 and l.startswith('SURA YA KWANZA'))
idx = []
for cid, head in starts:
    i = next(i for i in range(body_start, len(lines)) if lines[i].strip().startswith(head))
    idx.append((cid, i))
idx.sort(key=lambda x: x[1])
head_re = re.compile(r'^(\d+(\.\d+)+\.?|[A-Z]\.\d+)\s+\S')
item_re = re.compile(r'^([a-z]|[ivx]+|\d+)\)\s|^[•\-–]\s|^\d+\.\s')
chapters = []
for k, (cid, i) in enumerate(idx):
    j = idx[k + 1][1] if k + 1 < len(idx) else len(lines)
    title = lines[i].strip()
    blocks = []
    for raw in lines[i + 1:j]:
        l = raw.strip()
        if not l or re.match(r'^Page \d+ of \d+', l) or l.startswith('[This note'):
            continue
        if head_re.match(l) and len(l) < 90:
            blocks.append({'h': l}); continue
        prev = blocks[-1] if blocks else None
        new = (prev is None or 'h' in prev or item_re.match(l) or
               (prev['p'].rstrip().endswith(('.', ':', '?')) and l[:1].isupper()))
        if new:
            blocks.append({'p': l})
        else:
            prev['p'] += ' ' + l
    if cid == '12' and not blocks[0].get('h'):
        pass
    chapters.append({'id': cid, 'title': title.title() if cid != 'A' else 'Taarifa za Nyongeza kwa Dereva',
                     'blocks': blocks})
order = [c for c, _ in starts]
chapters.sort(key=lambda c: order.index(c['id']))
json.dump({'source': 'Kanuni za Udereva V.2', 'chapters': chapters},
          open(os.path.join(out, 'book.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=0)

# --- Questions -------------------------------------------------------------
bank = json.load(open(qpath, encoding='utf-8'))
json.dump(bank, open(os.path.join(out, 'questions.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print('modules', len(mods), 'chapters', len(chapters), 'questions', len(bank['questions']))
