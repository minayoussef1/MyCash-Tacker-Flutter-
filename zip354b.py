# -*- coding: utf-8 -*-
"""Build 354 with exactly the same path set as 353, so the package is comparable."""
import hashlib, os, zipfile

PROJ = '/tmp/work/proj'
REF = '/downloads/phase-353-392aabcf.zip'

with zipfile.ZipFile(REF) as z:
    names = [n for n in z.namelist() if not n.endswith('/')]

missing = [n for n in names if not os.path.exists(os.path.join(PROJ, n))]
present = [n for n in names if os.path.exists(os.path.join(PROJ, n))]

out = '/downloads/phase-354-tmp.zip'
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for rel in sorted(present):
        z.write(os.path.join(PROJ, rel), rel)
data = open(out, 'rb').read()
sha = hashlib.sha1(data).hexdigest()
final = '/downloads/phase-354-%s.zip' % sha[:8]
os.replace(out, final)
for old in os.listdir('/downloads'):
    if old.startswith('phase-354-') and old != os.path.basename(final):
        os.remove(os.path.join('/downloads', old))
print('zip', final)
print('sha1', sha)
print('files', len(present), 'of', len(names), 'in 353')
print('bytes', len(data))
print('missing from tree:', missing)
