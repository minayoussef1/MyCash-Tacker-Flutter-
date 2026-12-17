# -*- coding: utf-8 -*-
import hashlib, os, shutil, subprocess, zipfile

PROJ = '/tmp/work/proj'

# 1. version bump
p = os.path.join(PROJ, 'pubspec.yaml')
s = open(p, encoding='utf-8').read()
s = s.replace('version: 1.1.0+353', 'version: 1.1.0+354')
open(p, 'w', encoding='utf-8').write(s)

b = os.path.join(PROJ, 'lib/core/util/build_info.dart')
s = open(b, encoding='utf-8').read()
s = s.replace('const int kBuildNumber = 353;', 'const int kBuildNumber = 354;')
open(b, 'w', encoding='utf-8').write(s)

# 2. changelog
c = os.path.join(PROJ, 'CHANGELOG.md')
s = open(c, encoding='utf-8').read()
entry = u"""## 354 - iOS motion: no overshoot anywhere, and the sheet slides its own height

Five motion fixes, no visual redesign:

1. Sheet (stack_menu): the page used to translate by its own full height (852pt)
   with `easeOutBack`, so the sheet was off-screen for the first ~80% of the
   curve and popped in during the last 110ms with a 74pt overshoot. It now slides
   with `SlideTransition` by the sheet's own height with `easeOut`: visible from
   ~45ms, settles at 340ms, no overshoot. The blur ramp follows the same curve.
2. Toast (ios_feedback): `easeOutBack` -> `easeOut` on the entry curve (24pt
   travel, the overshoot was 2pt).
3. Onboarding checkmark: `elasticOut` 220ms -> `easeOut` 300ms, no oscillation.
4. Onboarding badge float removed: `_Float`/`_FloatState` (3600ms, dy 5, 0.012rad)
   deleted, replaced by the static `_Still` passthrough. Elements stay still.
5. After all of the above the tree contains zero `easeOutBack`, zero
   `elasticOut`, zero `Curves.elastic*` and zero `Curves.bounce*`.

flutter analyze: No issues found. Tests: 221/221.

"""
s = s.replace(u"## 353 - flutter analyze is clean: no issues found", entry + u"## 353 - flutter analyze is clean: no issues found", 1)
open(c, 'w', encoding='utf-8').write(s)

# 3. harness files out of the tree
harness = '/tmp/harness354'
os.makedirs(harness, exist_ok=True)
for f in os.listdir(os.path.join(PROJ, 'test')):
    if f.startswith('_') and f.endswith('.dart'):
        shutil.move(os.path.join(PROJ, 'test', f), os.path.join(harness, f))

# 4. zip
out = '/downloads/phase-354-tmp.zip'
if os.path.exists(out):
    os.remove(out)
skip = {'build', '.dart_tool', '.git', 'android/.gradle', '.idea'}
files = []
for root, dirs, names in os.walk(PROJ):
    dirs[:] = [d for d in dirs if os.path.relpath(os.path.join(root, d), PROJ) not in skip]
    for n in names:
        rel = os.path.relpath(os.path.join(root, n), PROJ)
        if rel.startswith('build/') or rel.startswith('.dart_tool/'):
            continue
        if n.endswith('.py') and os.path.dirname(rel) == '':
            continue
        if n.startswith('mock_') and n.endswith('.html'):
            continue
        if n in ('flutter_01.log',) or n.endswith('.iml'):
            continue
        files.append(rel)
files.sort()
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
