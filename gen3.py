# -*- coding: utf-8 -*-
CSS = """
  @font-face { font-family: Cairo; src: url('test/fonts/Cairo-400.ttf'); font-weight: 400; }
  @font-face { font-family: Cairo; src: url('test/fonts/Cairo-600.ttf'); font-weight: 600; }
  @font-face { font-family: Cairo; src: url('test/fonts/Cairo-700.ttf'); font-weight: 700; }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body { background: #DDDDE2; font-family: Cairo, sans-serif; }
  .wrap { display: flex; gap: 16px; padding: 12px; align-items: flex-start; }
  .col { width: 393px; background: #F2F2F7; border-radius: 8px; padding-bottom: 10px; }
  .cap { font-size: 15px; font-weight: 700; padding: 8px 8px 3px; color: #111; }
  .why { font-size: 12px; color: #3C3C43; padding: 0 8px 8px; line-height: 1.5; min-height: 56px; }
  .nav { height: 48px; display: flex; align-items: flex-end; justify-content: center; padding-bottom: 6px; }
  .nav .title { font-size: 21px; font-weight: 700; }
  .search { margin: 0 16px 10px; height: 30px; border-radius: 10px; background: #E4E4E9; color: #8E8E93;
            font-size: 12.5px; display: flex; align-items: center; justify-content: flex-end; padding: 0 10px; }
  .group { margin: 0 16px 10px; }
  .hdr { font-size: 12px; color: #8E8E93; margin: 0 4px 5px; }
  .card { background: #fff; border-radius: 12px; overflow: hidden; }
  .row { display: flex; align-items: center; min-height: 40px; padding: 2px 12px; border-bottom: .5px solid #E5E5EA; }
  .row:last-child { border-bottom: none; }
  .ic { width: 27px; height: 27px; border-radius: 7px; display: flex; align-items: center;
        justify-content: center; color: #fff; font-size: 13px; margin-left: 10px; flex: 0 0 27px; }
  .mid { flex: 1; }
  .lab { font-size: 14.5px; color: #000; }
  .sub { font-size: 10.5px; color: #8E8E93; line-height: 1.3; }
  .val { font-size: 13px; color: #8E8E93; }
  .chev { color: #C4C4C6; font-size: 14px; margin-right: 5px; }
  .toggle { width: 40px; height: 24px; border-radius: 12px; background: #34C759; position: relative; }
  .toggle i { position: absolute; top: 2px; left: 2px; width: 20px; height: 20px; border-radius: 10px; background: #fff; box-shadow: 0 1px 2px rgba(0,0,0,.2); }
"""
BLUE='#007AFF'; GREEN='#34C759'; GRAY='#8E8E93'; PURPLE='#AF52DE'; ORANGE='#FF9500'; TEAL='#5AC8FA'; RED='#FF3B30'

def row(ic,color,lab,val=None,sub=None,toggle=False):
    s='<div class="row"><div class="ic" style="background:%s">%s</div><div class="mid"><div class="lab">%s</div>'%(color,ic,lab)
    if sub: s+='<div class="sub">%s</div>'%sub
    s+='</div>'
    if val: s+='<div class="val">%s</div>'%val
    if toggle: s+='<div class="toggle"><i></i></div>'
    else: s+='<div class="chev">‹</div>'
    return s+'</div>'

def group(hdr,rows):
    return '<div class="group"><div class="hdr">%s</div><div class="card">%s</div></div>'%(hdr,''.join(rows))

def col(cap,why,title,groups,search=True):
    s='<div class="col"><div class="cap">%s</div><div class="why">%s</div>'%(cap,why)
    s+='<div class="nav"><div class="title">%s</div></div>'%title
    if search: s+='<div class="search">بحث</div>'
    return s+''.join(groups)+'</div>'

# ---------- sub-screen المشتركة ----------
sub_groups=[
 group('التنبيهات',[
  row('◉',RED,'التذكيرات','مفتوح'),
  row('▤',GREEN,'رسائل البنك','مفعّل'),
  row('▤',BLUE,'إشعارات التطبيقات','مفعّل'),
  row('◉',GRAY,'التطبيق يرد عليك بصوت','مفعول'),
  row('◉',ORANGE,'ذاكرة الصوت'),
 ]),
 group('المال',[
  row('▦',BLUE,'بداية الأسبوع','السبت'),
  row('▤',PURPLE,'الفئات'),
 ]),
 group('البيانات',[
  row('▦',BLUE,'تقرير الشهر'),
  row('▦',TEAL,'النسخ الاحتياطي','أول أمس'),
  row('▤',TEAL,'النقل'),
  row('▤',RED,'مسح البيانات'),
 ]),
 group('التطبيق',[
  row('ⓘ',GRAY,'حول التطبيق'),
  row('?',BLUE,'المساعدة'),
  row('◉',PURPLE,'الجولة'),
  row('▤',GRAY,'سجل الأخطاء'),
 ]),
]

A=[group('الحساب',[row('◉',BLUE,'مدخلي'),row('◉',BLUE,'العائلة'),row('▤',GREEN,'المرتب')]),
   group('المال',[row('▤',GRAY,'العملة','ج.م'),row('▦',BLUE,'بداية الشهر','١'),row('٪',GREEN,'النسبة','2.5%')]),
   group('المظهر',[row('✎',PURPLE,'المظهر واللغة','داكن'),row('⌂',BLUE,'الرئيسية')]),
   group('الأمان',[row('⚿',GRAY,'القفل','مفيش'),row('⚿',GRAY,'منع لقطات الشاشة',toggle=True)]),
   group('التنبيهات والبيانات',[row('◉',RED,'التنبيهات والبيانات','١٥ وظيفة','sub')])]
A[-1]=group('التنبيهات والبيانات',[row('◉',RED,'التنبيهات والبيانات',None,'٥ تنبيهات · المال · البيانات · التطبيق')])

B=[group('الحساب',[row('◉',BLUE,'مدخلي',None,'الحساب والعائلة والمرتب'),row('⚿',GRAY,'القفل',None,'التطبيق · لقطات الشاشة')]),
   group('المال',[row('▦',BLUE,'العملة وبداية الشهر',None,'ج.م · يبدأ يوم ١ · الأسبوع سبت'),row('٪',GREEN,'النسبة','2.5%'),row('▤',PURPLE,'الفئات')]),
   group('المظهر',[row('✎',PURPLE,'المظهر واللغة',None,'داكن · العربية · الألوان والخط'),row('⌂',BLUE,'الرئيسية',None,'شكل الكروت · الوجبات')]),
   group('التنبيهات',[row('◉',RED,'التذكيرات والرسائل',None,'تذكيرات · بنك · إشعارات'),row('◉',GRAY,'الإدخال الصوتي',None,'الرد بالصوت · ذاكرة الصوت')]),
   group('البيانات والتطبيق',[row('▦',TEAL,'النسخ والنقل',None,'أول أمس · التصدير'),row('▦',BLUE,'تقرير الشهر'),row('▤',RED,'مسح البيانات'),row('ⓘ',GRAY,'حول التطبيق',None,'المساعدة · الجولة · سجل الأخطاء')])]

C=[group('الحساب',[row('◉',BLUE,'مدخلي')]),
   group('المال',[row('▤',GRAY,'العملة','ج.م'),row('▦',BLUE,'بداية الشهر','١'),row('▦',BLUE,'بداية الأسبوع','السبت'),row('٪',GREEN,'النسبة','2.5%'),row('▤',PURPLE,'الفئات')]),
   group('المظهر',[row('✎',PURPLE,'المظهر واللغة','داكن'),row('⌂',BLUE,'الرئيسية')]),
   group('الأمان',[row('⚿',GRAY,'القفل','مفيش'),row('⚿',GRAY,'منع لقطات الشاشة',toggle=True)]),
   group('المزيد',[row('◉',RED,'التنبيهات','مفتوح'),row('▦',TEAL,'النسخ الاحتياطي','أول أمس'),row('ⓘ',GRAY,'حول التطبيق')])]

def count(groups): return sum(g.count('<div class="row">') for g in groups)

html='<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><style>%s</style></head><body><div class="wrap">'%CSS
html+=col('أ) شاشات فرعية · ٥ مجموعات، ١١ صف',
  'المجموعات التقيلة بقت صف واحد بيفتح شاشة. أقصر قايمة على الشاشة، وكل حاجة على دوسة زيادة. أوحش حاجة في اللي بيتغيّر كتير: مش باين من الشاشة التنبيهات شغالة ولا لأ.',
  'الإعدادات',A)
html+=col('ب) مسطّح · ٥ مجموعات، ١٣ صف',
  'صف واحد لكل مفهوم، وتفاصيله مكتوبة تحته. أقلّ قراية وأسرع وصول، بس بيخبّي كتير جوه الصفوف: تغيير العملة بدوسة زيادة، والشاشة بتبان فاضية.',
  'الإعدادات',B)
html+=col('ج) زي iOS · ٥ مجموعات، ١٣ صف',
  'اللي بيتغيّر كتير سايبه على الشاشة، والباقي متجمّع في «المزيد» وفي التنبيهات. أحسن توازن: التنبيهات والنسخ باينين، ومفيش حاجة مهمة مستخبية.',
  'الإعدادات',C)
html+=col('شاشة فرعية — بتخدم (أ) و(ج) · ٤ أقسام، ١٥ صف',
  'اللي نسخة (أ) بتخبّيه دوسة واحدة، ونسخة (ج) بتوصله من صفوف «المزيد». كل وظايف شاشة الضبط الحالية موجودة هنا، مفيش حاجة ضاعت.',
  'التنبيهات والبيانات',sub_groups,search=False)
html+='</div></body></html>'
open('/tmp/work/proj/mock_settings_3.html','w').write(html)
print('A rows',count(A),'B rows',count(B),'C rows',count(C),'sub rows',count(sub_groups))
