# -*- coding: utf-8 -*-
"""Build 355 with the 354 path set plus any file added since."""
import hashlib, os, zipfile

PROJ = '/tmp/work/proj'
REF = '/downloads/phase-354-d9cacaff.zip'
ROOTS = ('lib', 'test', 'native', 'assets', 'shaders')
TOP = ('CHANGELOG.md', 'pubspec.yaml', 'pubspec.lock')

with zipfile.ZipFile(REF) as z:
    ref = set(n for n in z.namelist() if not n.endswith('/'))

now = set(ref)
for r in ROOTS:
    for root, dirs, names in os.walk(os.path.join(PROJ, r)):
        for n in names:
            rel = os.path.relpath(os.path.join(root, n), PROJ)
            if rel.startswith('test/') and os.path.basename(rel).startswith('_'):
                continue
            if rel.startswith('test/failures/') or rel.startswith('test/goldens/'):
                continue
            now.add(rel)
for t in TOP:
    now.add(t)

missing = [n for n in sorted(ref) if not os.path.exists(os.path.join(PROJ, n))]
added = sorted(now - ref)
present = sorted(n for n in now if os.path.exists(os.path.join(PROJ, n)))

out = '/downloads/phase-355-tmp.zip'
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for rel in present:
        z.write(os.path.join(PROJ, rel), rel)
data = open(out, 'rb').read()
sha = hashlib.sha1(data).hexdigest()
final = '/downloads/phase-355-%s.zip' % sha[:8]
os.replace(out, final)
for old in os.listdir('/downloads'):
    if old.startswith('phase-355-') and old != os.path.basename(final):
        os.remove(os.path.join('/downloads', old))
print('zip', final)
print('sha1', sha)
print('files', len(present))
print('bytes', len(data))
print('missing vs 354:', missing)
print('added since 354:', added)
