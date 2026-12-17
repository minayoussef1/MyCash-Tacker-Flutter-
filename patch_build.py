p = 'build_cmp.py'
s = open(p, encoding='utf-8').read()
s = s.replace("    panel_w, panel_h = zw + pad * 2, zh + pad * 2",
              "    panel_w, panel_h = zw + pad * 2, zh + pad")
s = s.replace(""".panel {{ width: {pw}px; height: {ph}px; background: {scrim}; border-radius: 12px;
            overflow: hidden; padding: {pad}px; margin-top: 8px;
            box-shadow: 0 1px 10px rgba(0,0,0,.20); }}""",
              """.panel {{ width: {pw}px; height: {ph}px; background: {scrim}; border-radius: 12px 12px 0 0;
            overflow: hidden; padding: {pad}px {pad}px 0 {pad}px; margin-top: 8px;
            box-shadow: 0 1px 10px rgba(0,0,0,.20); }}""")
open(p, 'w', encoding='utf-8').write(s)
print('patched', 'zh + pad' in s)
