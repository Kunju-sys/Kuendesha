"""Apply the owner's decisions from the review spreadsheet to the bundled question bank.

Usage (from the repo root):
  python3 tool/import_review.py Question_bank_review_v1.xlsx

Reads the Status and Reviewer notes columns on each tab (approved / rejected / draft; "edit"
counts as draft until the text is fixed in the bank) and writes them into
assets/content/questions.json. Only approved questions reach learners.
Needs: pip install openpyxl
"""
import json, os, sys

import openpyxl

here = os.path.dirname(os.path.abspath(__file__))
qpath = os.path.join(here, '..', 'assets', 'content', 'questions.json')
bank = json.load(open(qpath, encoding='utf-8'))
by_id = {q['id']: q for q in bank['questions']}
wb = openpyxl.load_workbook(sys.argv[1], data_only=True)
changed = {'approved': 0, 'rejected': 0, 'draft': 0}
for ws in wb.worksheets:
    rows = list(ws.iter_rows(values_only=True))
    if not rows or rows[0][0] != 'ID':
        continue
    head = [str(h or '') for h in rows[0]]
    if 'Status' not in head:
        continue
    si, ni = head.index('Status'), head.index('Reviewer notes') if 'Reviewer notes' in head else None
    for r in rows[1:]:
        qid = r[0]
        if not qid or qid not in by_id:
            continue
        st = str(r[si] or '').strip().lower()
        st = {'approve': 'approved', 'ok': 'approved', 'reject': 'rejected', 'edit': 'draft'}.get(st, st)
        if st not in changed:
            continue
        by_id[qid]['status'] = st
        if ni is not None and r[ni]:
            by_id[qid]['review_note'] = str(r[ni])
        changed[st] += 1
json.dump(bank, open(qpath, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(changed)
