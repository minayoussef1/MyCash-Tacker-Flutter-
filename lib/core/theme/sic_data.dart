/// أيقونات التطبيق القديم (SIC) كما هي: مسارات SVG داخل viewBox 24x24.
const Map<String, String> kSic = {
  // (378) مايك: الأيقونة اللي في قلب الرئيسية الجديدة. مسار lucide،
  // نفس سماكة باقي المجموعة، فمش جاية من مكان تاني.
  'edit': '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/>',
  'mic': '<rect x="9" y="2" width="6" height="12" rx="3"/>'
      '<path d="M5 10a7 7 0 0 0 14 0"/><line x1="12" y1="19" x2="12" y2="22"/>',
  'person': r'''<circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/>''',
  'devices': r'''<rect x="3" y="4" width="13" height="10" rx="2"/><path d="M8 20h4M10 14v6"/><rect x="17" y="8" width="4" height="12" rx="1"/>''',
  'cloud': r'''<path d="M7 18a4.5 4.5 0 0 1-.5-9A6 6 0 0 1 18 10.5a3.5 3.5 0 0 1 .5 7.5z"/>''',
  'bell': r'''<path d="M6 16v-5a6 6 0 0 1 12 0v5l2 2H4z"/><path d="M10 21h4"/>''',
  'palette': r'''<circle cx="12" cy="12" r="9"/><circle cx="8" cy="10" r="1.2"/><circle cx="12" cy="7.5" r="1.2"/><circle cx="16" cy="10" r="1.2"/>''',
  'globe': r'''<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3.5 3 14.5 0 18M12 3c-3 3.5-3 14.5 0 18"/>''',
  'help': r'''<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.3-1 .9-1 1.7M12 17h.01"/>''',
  'info': r'''<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5h.01"/>''',
  'goal': r'''<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="5"/><circle cx="12" cy="12" r="1"/>''',
  'mail': r'''<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>''',
  'send': r'''<path d="M21 4L3 11l7 2 2 7 9-16z"/><path d="M10 13l5-5"/>''',
  'play': r'''<rect x="3" y="6" width="18" height="12" rx="3"/><path d="M10 9.5v5l4.5-2.5z"/>''',
  'chat': r'''<path d="M4 5h16v11H9l-5 4z"/>''',
  'wallet': r'''<rect x="3" y="6" width="18" height="13" rx="3"/><path d="M3 10h18M16 15h2"/>''',
  'lock': r'''<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>''',
  'plus': r'''<path d="M12 5v14M5 12h14"/>''',
  'cal': r'''<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>''',
  'coin': r'''<circle cx="12" cy="12" r="9"/><path d="M12 7v10M9.5 9.5c0-1 1-1.5 2.5-1.5s2.5.5 2.5 1.5-1 1.5-2.5 2-2.5 1-2.5 2 1 1.5 2.5 1.5 2.5-.5 2.5-1.5"/>''',
  'heart': r'''<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.5A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>''',
  'bulb': r'''<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-4 10.5c.7.7 1 1.5 1 2.5h6c0-1 .3-1.8 1-2.5A6 6 0 0 0 12 3z"/>''',
  'list': r'''<path d="M8 6h13M8 12h13M8 18h13"/><circle cx="4" cy="6" r="1"/><circle cx="4" cy="12" r="1"/><circle cx="4" cy="18" r="1"/>''',
  'trend': r'''<path d="M3 17l6-6 4 4 8-8M15 7h6v6"/>''',
  'chart': r'''<path d="M4 20V10M10 20V4M16 20v-8M22 20H2"/>''',
  'pie': r'''<circle cx="12" cy="12" r="9"/><path d="M12 3v9h9"/>''',
  'tv': r'''<rect x="3" y="5" width="18" height="12" rx="2"/><path d="M8 21h8M12 17v4"/>''',
  'bill': r'''<path d="M6 3h12v18l-3-2-3 2-3-2-3 2z"/><path d="M9 8h6M9 12h6"/>''',
  'repeat': r'''<path d="M17 2l4 4-4 4"/><path d="M3 11V9a3 3 0 0 1 3-3h15"/><path d="M7 22l-4-4 4-4"/><path d="M21 13v2a3 3 0 0 1-3 3H3"/>''',
  'trophy': r'''<path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 6H4v1a4 4 0 0 0 4 4M16 6h4v1a4 4 0 0 1-4 4M12 13v4M8 21h8M10 17h4"/>''',
  'up': r'''<path d="M12 19V5M5 12l7-7 7 7"/>''',
  'down': r'''<path d="M12 5v14M5 12l7 7 7-7"/>''',
};

/// أيقونات الدوك: الرئيسية والإعدادات (خطي + ممتلئ)
const String kHomeOutline =
    r'''<path d="M3.2 11.3 12 3.8l8.8 7.5"/><path d="M5.6 9.9V19a1.8 1.8 0 0 0 1.8 1.8h9.2a1.8 1.8 0 0 0 1.8-1.8V9.9"/><path d="M9.8 20.8v-5.4a.9.9 0 0 1 .9-.9h2.6a.9.9 0 0 1 .9.9v5.4"/>''';
const String kHomeFilled =
    r'''<path fill-rule="evenodd" d="M11.2 3.5a1.3 1.3 0 0 1 1.6 0l8.6 7.3a.9.9 0 0 1-.6 1.6H19v6.7a2.2 2.2 0 0 1-2.2 2.2h-2.6v-5.4a.9.9 0 0 0-.9-.9h-2.6a.9.9 0 0 0-.9.9v5.4H7.2A2.2 2.2 0 0 1 5 19.1v-6.7H3.2a.9.9 0 0 1-.6-1.6z"/>''';
const String kGearOutline =
    r'''<path d="M10.11 4.95 L10.53 2.72 L13.47 2.72 L13.89 4.95 L15.65 5.68 L17.53 4.40 L19.60 6.47 L18.32 8.35 L19.05 10.11 L21.28 10.53 L21.28 13.47 L19.05 13.89 L18.32 15.65 L19.60 17.53 L17.53 19.60 L15.65 18.32 L13.89 19.05 L13.47 21.28 L10.53 21.28 L10.11 19.05 L8.35 18.32 L6.47 19.60 L4.40 17.53 L5.68 15.65 L4.95 13.89 L2.72 13.47 L2.72 10.53 L4.95 10.11 L5.68 8.35 L4.40 6.47 L6.47 4.40 L8.35 5.68Z"/><circle cx="12" cy="12" r="2.9"/>''';
const String kGearFilled =
    r'''<path fill-rule="evenodd" d="M10.11 4.95 L10.53 2.72 L13.47 2.72 L13.89 4.95 L15.65 5.68 L17.53 4.40 L19.60 6.47 L18.32 8.35 L19.05 10.11 L21.28 10.53 L21.28 13.47 L19.05 13.89 L18.32 15.65 L19.60 17.53 L17.53 19.60 L15.65 18.32 L13.89 19.05 L13.47 21.28 L10.53 21.28 L10.11 19.05 L8.35 18.32 L6.47 19.60 L4.40 17.53 L5.68 15.65 L4.95 13.89 L2.72 13.47 L2.72 10.53 L4.95 10.11 L5.68 8.35 L4.40 6.47 L6.47 4.40 L8.35 5.68Z M15 12a3 3 0 1 0-6 0a3 3 0 1 0 6 0z"/>''';

const kDockReports = r'<rect x="2" y="12" width="5" height="10" rx="1.5"/>'
    r'<rect x="9.5" y="7" width="5" height="15" rx="1.5"/>'
    r'<rect x="17" y="2" width="5" height="20" rx="1.5"/>';
const kDockLog =
    r'<path fill-rule="evenodd" d="M6 2a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2H6zm1 5h10v1.5H7V7zm0 4h10v1.5H7V11zm0 4h7v1.5H7V15z"/>';

