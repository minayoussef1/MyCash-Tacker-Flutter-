# -*- coding: utf-8 -*-
"""Rebuild the 354 zip with exactly the 353 packaging rule: lib, test, native,
assets, shaders + CHANGELOG.md, pubspec.yaml, pubspec.lock."""
import hashlib, os, zipfile

PROJ = '/tmp/work/proj'
ROOTS = ('lib', 'test', 'native', 'assets', 'shaders')
TOP = ('CHANGELOG.md', 'pubspec.yaml', 'pubspec.lock')

files = []
for r in ROOTS:
    base = os.path.join(PROJ, r)
    for root, dirs, names in os.walk(base):
        for n in names:
            rel = os.path.relpath(os.path.join(root, n), PROJ)
            if rel.startswith('test/') and os.path.basename(rel).startswith('_'):
                continue
            if rel.startswith('test/failures/'):
                continue
            files.append(rel)
for t in TOP:
    files.append(t)
files.sort()

out = '/downloads/phase-354-tmp.zip'
if os.path.exists(out):
    os.remove(out)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for rel in files:
        z.write(os.path.join(PROJ, rel), rel)
data = open(out, 'rb').read()
sha = hashlib.sha1(data).hexdigest()
final = '/downloads/phase-354-%s.zip' % sha[:8]
os.replace(out, final)
print('zip', final)
print('sha1', sha)
print('files', len(files))
print('bytes', len(data))
for old in os.listdir('/downloads'):
    if old.startswith('phase-354-') and old != os.path.basename(final):
        os.remove(os.path.join('/downloads', old))
