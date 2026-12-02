// نصوص سياسة الخصوصية وشروط الاستخدام بكل اللغات اللي التطبيق بيعرضها.
// المصدر واحد مع النسخة المنشورة على الويب (legal/privacy.html و legal/terms.html).
// أي تعديل في النص لازم يتعمل في الاتنين، وترفع رقم الإصدار في legal.dart
// عشان التطبيق يطلب الموافقة تاني.

class LegalSection {
  final Map<String, String> t;
  final Map<String, List<String>> p;
  const LegalSection({required this.t, required this.p});

  /// عنوان القسم بلغة المستخدم، وبعدها إنجليزي، وبعدها عربي.
  String title(String lang) => t[lang] ?? t['en'] ?? t['ar'] ?? '';

  /// فقرات القسم بنفس الترتيب.
  List<String> paras(String lang) => p[lang] ?? p['en'] ?? p['ar'] ?? const [];
}

const List<LegalSection> privacySections = [
  LegalSection(
    t: {
      'ar': 'مين إحنا',
      'en': 'Who we are',
      'fr': 'Qui nous sommes',
      'de': 'Wer wir sind',
      'it': 'Chi siamo',
      'zh': '我们是谁',
      'ja': '運営者について',
    },
    p: {
      'ar': [
        '«My Cash: Tracker» تطبيق مصاريف شخصية بيشتغل على جهازك. المطوّر: مينا مكسيموس. للتواصل بخصوص الخصوصية: mena.yoosef2025@gmail.com.',
        'آخر تحديث: 1 ديسمبر 2026 · إصدار السياسة: 1.',
      ],
      'en': [
        'My Cash: Tracker is a personal expense app that runs on your own device. Developer: Mina Maximos. Privacy contact: mena.yoosef2025@gmail.com.',
        'Last updated: 1 December 2026. Policy version: 1.',
      ],
      'fr': [
        'My Cash: Tracker est une application de dépenses personnelles qui fonctionne sur votre propre appareil. Développeur : Mina Maximos. Contact pour la confidentialité : mena.yoosef2025@gmail.com.',
        'Dernière mise à jour : 1er décembre 2026. Version de la politique : 1.',
      ],
      'de': [
        'My Cash: Tracker ist eine App für persönliche Ausgaben, die auf deinem eigenen Gerät läuft. Entwickler: Mina Maximos. Kontakt für Datenschutz: mena.yoosef2025@gmail.com.',
        'Zuletzt aktualisiert: 1. Dezember 2026. Version der Richtlinie: 1.',
      ],
      'it': [
        'My Cash: Tracker è un\'app per le spese personali che funziona sul tuo dispositivo. Sviluppatore: Mina Maximos. Contatto per la privacy: mena.yoosef2025@gmail.com.',
        'Ultimo aggiornamento: 1 dicembre 2026. Versione dell\'informativa: 1.',
      ],
      'zh': [
        'My Cash: Tracker 是一款在你自己的设备上运行的个人记账应用。开发者：Mina Maximos。隐私联系方式：mena.yoosef2025@gmail.com。',
        '最后更新：2026 年 12 月 1 日。政策版本：1。',
      ],
      'ja': [
        'My Cash: Tracker は、お使いの端末上で動作する個人向けの家計簿アプリです。開発者：Mina Maximos。プライバシーに関する連絡先：mena.yoosef2025@gmail.com。',
        '最終更新：2026年12月1日。ポリシーのバージョン：1。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'بياناتك بتتخزن فين',
      'en': 'Where your data lives',
      'fr': 'Où sont stockées vos données',
      'de': 'Wo deine Daten liegen',
      'it': 'Dove sono i tuoi dati',
      'zh': '你的数据存放在哪里',
      'ja': 'データの保存場所',
    },
    p: {
      'ar': [
        'كل اللي بتكتبه في التطبيق (المصروفات، الدخل، الفئات، الملاحظات، صور الفواتير، الإعدادات) بيتخزن في ملفات خاصة بالتطبيق على جهازك. مفيش نسخة من البيانات دي عندنا ومفيش سيرفر بتاعنا بيستقبلها.',
        'لو عندك أكتر من بروفايل داخل التطبيق، كل بروفايل ليه ملفه لوحده على نفس الجهاز. لو مسحت التطبيق أو مسحت بياناته من إعدادات أندرويد، الملفات دي بتتمسح ومش بنقدر نرجّعها.',
      ],
      'en': [
        'Everything you enter (expenses, income, categories, notes, bill photos, settings) is stored in the app\'s own files on your device. We keep no copy of it and no server of ours receives it.',
        'If you use more than one profile inside the app, each profile has its own file on the same device. If you uninstall the app or clear its data in Android settings, those files are deleted and we cannot restore them.',
      ],
      'fr': [
        'Tout ce que vous saisissez (dépenses, revenus, catégories, notes, photos de reçus, réglages) est stocké dans les fichiers propres à l\'application, sur votre appareil. Nous n\'en gardons aucune copie et aucun serveur nous appartenant ne les reçoit.',
        'Si vous utilisez plusieurs profils dans l\'application, chacun a son propre fichier sur le même appareil. Si vous désinstallez l\'application ou effacez ses données dans les réglages Android, ces fichiers sont supprimés et nous ne pouvons pas les restaurer.',
      ],
      'de': [
        'Alles, was du eingibst (Ausgaben, Einnahmen, Kategorien, Notizen, Belegfotos, Einstellungen), wird in den eigenen Dateien der App auf deinem Gerät gespeichert. Wir behalten keine Kopie davon, und kein Server von uns erhält sie.',
        'Wenn du mehrere Profile in der App nutzt, hat jedes seine eigene Datei auf demselben Gerät. Wenn du die App deinstallierst oder ihre Daten in den Android-Einstellungen löschst, werden diese Dateien gelöscht, und wir können sie nicht wiederherstellen.',
      ],
      'it': [
        'Tutto ciò che inserisci (spese, entrate, categorie, note, foto degli scontrini, impostazioni) viene salvato nei file dell\'app sul tuo dispositivo. Non ne conserviamo copia e nessun nostro server li riceve.',
        'Se usi più profili nell\'app, ognuno ha il proprio file sullo stesso dispositivo. Se disinstalli l\'app o cancelli i suoi dati nelle impostazioni Android, quei file vengono eliminati e non possiamo recuperarli.',
      ],
      'zh': [
        '你在应用里输入的所有内容（支出、收入、分类、备注、票据照片、设置）都保存在设备上应用自己的文件中。我们不保留副本，也没有我们的服务器接收这些数据。',
        '如果你在应用中使用多个档案，每个档案在同一台设备上有各自的文件。如果你卸载应用或在 Android 设置中清除应用数据，这些文件会被删除，我们无法恢复。',
      ],
      'ja': [
        'アプリに入力したすべての内容（支出、収入、カテゴリ、メモ、レシート写真、設定）は、端末上のアプリ専用ファイルに保存されます。当方にコピーはなく、当方のサーバーが受け取ることもありません。',
        'アプリ内で複数のプロファイルを使う場合、それぞれが同じ端末上に独自のファイルを持ちます。アプリをアンインストールするか、Android の設定でアプリのデータを消去すると、これらのファイルは削除され、復元できません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'النسخة الاحتياطية على جوجل درايف (اختيارية)',
      'en': 'Optional Google Drive backup',
      'fr': 'Sauvegarde Google Drive (facultative)',
      'de': 'Google-Drive-Sicherung (optional)',
      'it': 'Backup su Google Drive (facoltativo)',
      'zh': 'Google 云端硬盘备份（可选）',
      'ja': 'Google ドライブへのバックアップ（任意）',
    },
    p: {
      'ar': [
        'لو فعّلت النسخة على درايف وسجّلت دخول بحساب جوجل، التطبيق بيرفع نسخة في مساحة مخفية خاصة بالتطبيق (appDataFolder) جوه درايف. التطبيق مش شايف ولا بيقرأ أي ملف تاني في درايف بتاعك، والصلاحية الوحيدة اللي بيطلبها هي drive.appdata.',
        'النسخة بتتشفّر على جهازك قبل الرفع بمفتاح متولّد من كلمة السر اللي انت بتحددها (AES-256-GCM)، فجوجل مش بتقدر تقرأ محتوى النسخة. التطبيق بيحتفظ بآخر 3 نسخ ويمسح الأقدم تلقائياً.',
        'تقدر تسجّل خروج من درايف في أي وقت، وتمسح أي نسخة من شاشة النسخ (بعد إدخال كلمة سرها).',
      ],
      'en': [
        'If you turn on Drive backup and sign in with a Google account, the app uploads a backup into a hidden area that belongs to the app (appDataFolder) inside your Drive. The app cannot see or read any other file in your Drive, and the only permission it requests is drive.appdata.',
        'The backup is encrypted on your device before upload with a key derived from the password you choose (AES-256-GCM), so Google cannot read the contents. The app keeps the 3 most recent backups and deletes older ones automatically.',
        'You can sign out of Drive at any time, and delete any backup from the backup screen (after entering its password).',
      ],
      'fr': [
        'Si vous activez la sauvegarde Drive et vous connectez avec un compte Google, l\'application envoie une sauvegarde dans un espace masqué qui appartient à l\'application (appDataFolder) dans votre Drive. L\'application ne voit ni ne lit aucun autre fichier de votre Drive, et la seule autorisation demandée est drive.appdata.',
        'La sauvegarde est chiffrée sur votre appareil avant l\'envoi avec une clé dérivée du mot de passe que vous choisissez (AES-256-GCM), donc Google ne peut pas en lire le contenu. L\'application conserve les 3 sauvegardes les plus récentes et supprime les plus anciennes automatiquement.',
        'Vous pouvez vous déconnecter de Drive à tout moment et supprimer n\'importe quelle sauvegarde depuis l\'écran de sauvegarde (après avoir saisi son mot de passe).',
      ],
      'de': [
        'Wenn du die Drive-Sicherung aktivierst und dich mit einem Google-Konto anmeldest, lädt die App eine Sicherung in einen versteckten Bereich, der zur App gehört (appDataFolder), in deinem Drive. Die App sieht und liest keine andere Datei in deinem Drive, und die einzige angeforderte Berechtigung ist drive.appdata.',
        'Die Sicherung wird auf deinem Gerät verschlüsselt, bevor sie hochgeladen wird, mit einem Schlüssel aus deinem gewählten Passwort (AES-256-GCM). Google kann den Inhalt also nicht lesen. Die App behält die 3 neuesten Sicherungen und löscht ältere automatisch.',
        'Du kannst dich jederzeit von Drive abmelden und jede Sicherung im Sicherungsbildschirm löschen (nach Eingabe ihres Passworts).',
      ],
      'it': [
        'Se attivi il backup su Drive e accedi con un account Google, l\'app carica un backup in uno spazio nascosto che appartiene all\'app (appDataFolder) dentro il tuo Drive. L\'app non vede e non legge nessun altro file del tuo Drive, e l\'unico permesso richiesto è drive.appdata.',
        'Il backup viene cifrato sul dispositivo prima del caricamento con una chiave derivata dalla password che scegli (AES-256-GCM), quindi Google non può leggerne il contenuto. L\'app conserva i 3 backup più recenti ed elimina i più vecchi automaticamente.',
        'Puoi disconnetterti da Drive in qualsiasi momento ed eliminare qualsiasi backup dalla schermata di backup (dopo aver inserito la sua password).',
      ],
      'zh': [
        '如果你开启云端硬盘备份并用 Google 账号登录，应用会把备份上传到属于该应用的隐藏区域（appDataFolder）。应用看不到也读不到你云端硬盘里的其他任何文件，唯一申请的权限是 drive.appdata。',
        '备份在上传前会在你的设备上用你设置的密码派生出的密钥加密（AES-256-GCM），所以 Google 无法读取其中的内容。应用只保留最近 3 份备份，并自动删除更早的。',
        '你可以随时退出云端硬盘登录，并在备份页面删除任意备份（需要输入该备份的密码）。',
      ],
      'ja': [
        'ドライブへのバックアップを有効にして Google アカウントでログインすると、アプリはアプリ専用の隠し領域（appDataFolder）にバックアップをアップロードします。アプリはドライブ内の他のファイルを表示も読み取りもできず、要求する権限は drive.appdata のみです。',
        'バックアップはアップロード前に端末上で、あなたが決めたパスワードから作られた鍵で暗号化されます（AES-256-GCM）。そのため Google は内容を読めません。アプリは最新 3 件のみ保持し、古いものは自動で削除します。',
        'いつでもドライブからログアウトでき、バックアップ画面で任意のバックアップを削除できます（そのパスワードの入力が必要です）。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'كلمة سر النسخة',
      'en': 'Backup password',
      'fr': 'Mot de passe de sauvegarde',
      'de': 'Sicherungspasswort',
      'it': 'Password del backup',
      'zh': '备份密码',
      'ja': 'バックアップのパスワード',
    },
    p: {
      'ar': [
        'كلمة السر دي انت اللي بتحددها، ومفيش طريقة نسترجعها لو نسيتها، ومفيش حد عندنا يقدر يفكّ نسخة من غيرها.',
        'لو فعّلت النسخ التلقائي، التطبيق بيحفظ كلمة السر مشفّرة على جهازك باستخدام Android Keystore عشان النسخة تشتغل من غير ما يسألك كل مرة. ده مش مسموح غير لما قفل التطبيق (بصمة أو PIN) يكون مفعّل. لما تقفل النسخ التلقائي، كلمة السر المحفوظة بتتمسح.',
      ],
      'en': [
        'The password is one you choose. It cannot be recovered if you forget it, and nobody on our side can open a backup without it.',
        'If you turn on automatic backup, the app stores the password encrypted on your device using the Android Keystore so backups can run without asking each time. This is only allowed when the app lock (fingerprint or PIN) is enabled. Turning automatic backup off deletes the saved password.',
      ],
      'fr': [
        'Le mot de passe est celui que vous choisissez. Il ne peut pas être récupéré si vous l\'oubliez, et personne de notre côté ne peut ouvrir une sauvegarde sans lui.',
        'Si vous activez la sauvegarde automatique, l\'application conserve le mot de passe chiffré sur votre appareil via le Android Keystore, afin que les sauvegardes se fassent sans vous le demander à chaque fois. Cela n\'est possible que si le verrouillage de l\'application (empreinte ou code PIN) est activé. Désactiver la sauvegarde automatique efface le mot de passe enregistré.',
      ],
      'de': [
        'Das Passwort wählst du selbst. Es kann nicht wiederhergestellt werden, wenn du es vergisst, und niemand bei uns kann eine Sicherung ohne es öffnen.',
        'Wenn du die automatische Sicherung aktivierst, speichert die App das Passwort verschlüsselt auf deinem Gerät über den Android Keystore, damit Sicherungen ohne Nachfrage laufen. Das ist nur erlaubt, wenn die App-Sperre (Fingerabdruck oder PIN) aktiv ist. Beim Ausschalten der automatischen Sicherung wird das gespeicherte Passwort gelöscht.',
      ],
      'it': [
        'La password la scegli tu. Non può essere recuperata se la dimentichi e nessuno dalla nostra parte può aprire un backup senza di essa.',
        'Se attivi il backup automatico, l\'app salva la password cifrata sul dispositivo tramite Android Keystore, così i backup funzionano senza chiedertela ogni volta. Questo è consentito solo se il blocco dell\'app (impronta o PIN) è attivo. Disattivando il backup automatico la password salvata viene cancellata.',
      ],
      'zh': [
        '密码由你自己设置。忘记后无法找回，我们这边也没有人能打开没有密码的备份。',
        '如果你开启自动备份，应用会通过 Android Keystore 把密码加密保存在你的设备上，这样备份运行时不必每次都询问你。这只有在应用锁（指纹或 PIN）已开启时才允许。关闭自动备份会删除已保存的密码。',
      ],
      'ja': [
        'パスワードはあなたが決めるものです。忘れると復元できず、当方でもパスワードなしでバックアップを開くことはできません。',
        '自動バックアップを有効にすると、アプリは Android Keystore を使ってパスワードを端末上に暗号化して保存し、毎回尋ねずにバックアップを実行します。これはアプリのロック（指紋または PIN）が有効な場合に限られます。自動バックアップをオフにすると、保存されたパスワードは削除されます。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الرسائل النصية (SMS) — اختياري',
      'en': 'Text messages (SMS) - optional',
      'fr': 'Messages texte (SMS) — facultatif',
      'de': 'Textnachrichten (SMS) – optional',
      'it': 'Messaggi di testo (SMS) - facoltativo',
      'zh': '短信（SMS）——可选',
      'ja': 'SMS（任意）',
    },
    p: {
      'ar': [
        'لو منحت التطبيق صلاحية قراءة الرسائل، بيقرأ رسائل البنك أو المحفظة الواردة على جهازك عشان يقترح عليك مصروف. القراءة والتحليل بيحصلوا على الجهاز نفسه، والرسائل مش بتترفع لأي مكان.',
        'الاقتراحات بتظهرلك في قائمة وبتتسجل بس لما توافق عليها. تقدر تسحب الصلاحية من إعدادات أندرويد في أي وقت، ومن غيرها التطبيق مش بيقدر يقرأ أي رسالة.',
      ],
      'en': [
        'If you grant the SMS permission, the app reads incoming bank or wallet messages on your device to suggest an expense. Reading and parsing happen on the device itself, and messages are never uploaded anywhere.',
        'Suggestions appear in a list and are recorded only when you accept them. You can revoke the permission in Android settings at any time; without it the app cannot read any message.',
      ],
      'fr': [
        'Si vous accordez l\'autorisation SMS, l\'application lit les messages de votre banque ou de votre portefeuille sur votre appareil afin de vous proposer une dépense. La lecture et l\'analyse se font sur l\'appareil, et les messages ne sont jamais envoyés ailleurs.',
        'Les propositions apparaissent dans une liste et ne sont enregistrées que si vous les acceptez. Vous pouvez retirer l\'autorisation dans les réglages Android à tout moment ; sans elle, l\'application ne peut lire aucun message.',
      ],
      'de': [
        'Wenn du die SMS-Berechtigung erteilst, liest die App eingehende Nachrichten deiner Bank oder deines Wallets auf deinem Gerät, um eine Ausgabe vorzuschlagen. Lesen und Auswerten passieren auf dem Gerät, und die Nachrichten werden nie irgendwohin hochgeladen.',
        'Vorschläge erscheinen in einer Liste und werden nur gespeichert, wenn du sie annimmst. Du kannst die Berechtigung jederzeit in den Android-Einstellungen entziehen; ohne sie kann die App keine Nachricht lesen.',
      ],
      'it': [
        'Se concedi il permesso SMS, l\'app legge i messaggi in arrivo della tua banca o del tuo portafoglio sul dispositivo per proporti una spesa. Lettura e analisi avvengono sul dispositivo e i messaggi non vengono mai caricati da nessuna parte.',
        'I suggerimenti compaiono in un elenco e vengono registrati solo se li accetti. Puoi revocare il permesso nelle impostazioni Android in qualsiasi momento; senza di esso l\'app non può leggere alcun messaggio.',
      ],
      'zh': [
        '如果你授予短信权限，应用会在设备上读取银行或钱包发来的短信，用来为你建议一笔支出。读取和解析都在设备上完成，短信不会被上传到任何地方。',
        '建议会显示在一个列表里，只有你确认后才会记录。你可以随时在 Android 设置中撤销该权限；没有权限时应用无法读取任何短信。',
      ],
      'ja': [
        'SMS の権限を許可すると、アプリは端末上で銀行やウォレットからの受信メッセージを読み取り、支出の候補を提案します。読み取りと解析は端末上で行われ、メッセージがどこかへ送信されることはありません。',
        '候補はリストに表示され、あなたが承認した場合のみ記録されます。権限は Android の設定でいつでも取り消せます。権限がない場合、アプリはメッセージを読めません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الكاميرا والصور',
      'en': 'Camera and photos',
      'fr': 'Appareil photo et photos',
      'de': 'Kamera und Fotos',
      'it': 'Fotocamera e foto',
      'zh': '相机与照片',
      'ja': 'カメラと写真',
    },
    p: {
      'ar': [
        'التطبيق بيستخدم الكاميرا أو معرض الصور بس لما انت تختار تضيف صورة فاتورة. الصورة بتتخزن على جهازك جوه بيانات التطبيق، وبتدخل ضمن النسخة المشفّرة لو عملت نسخة. مفيش صور بتترفع لسيرفر بتاعنا.',
      ],
      'en': [
        'The app uses the camera or your photo library only when you choose to attach a bill photo. The image is stored on your device inside the app\'s data, and it is included in the encrypted backup if you make one. No photos are uploaded to any server of ours.',
      ],
      'fr': [
        'L\'application utilise l\'appareil photo ou votre galerie uniquement lorsque vous choisissez d\'ajouter une photo de reçu. L\'image est stockée sur votre appareil dans les données de l\'application, et elle est incluse dans la sauvegarde chiffrée si vous en faites une. Aucune photo n\'est envoyée vers un serveur nous appartenant.',
      ],
      'de': [
        'Die App nutzt die Kamera oder deine Galerie nur, wenn du ein Belegfoto hinzufügen möchtest. Das Bild wird auf deinem Gerät in den App-Daten gespeichert und ist in der verschlüsselten Sicherung enthalten, wenn du eine erstellst. Fotos werden nicht auf einen Server von uns hochgeladen.',
      ],
      'it': [
        'L\'app usa la fotocamera o la galleria solo quando scegli di allegare la foto di uno scontrino. L\'immagine viene salvata sul dispositivo nei dati dell\'app e inclusa nel backup cifrato se ne fai uno. Nessuna foto viene caricata su un nostro server.',
      ],
      'zh': [
        '只有当你选择添加票据照片时，应用才会使用相机或相册。图片会保存在设备上的应用数据中；如果你做了备份，它也会包含在加密备份里。照片不会上传到我们的服务器。',
      ],
      'ja': [
        'アプリがカメラやフォトライブラリを使うのは、あなたがレシート写真を追加するときだけです。画像は端末上のアプリデータに保存され、バックアップを作成した場合は暗号化バックアップにも含まれます。写真が当方のサーバーに送信されることはありません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الميكروفون والإدخال بالصوت',
      'en': 'Microphone and voice entry',
      'fr': 'Microphone et saisie vocale',
      'de': 'Mikrofon und Spracheingabe',
      'it': 'Microfono e inserimento vocale',
      'zh': '麦克风与语音输入',
      'ja': 'マイクと音声入力',
    },
    p: {
      'ar': [
        'الإدخال بالصوت بيستخدم خدمة التعرّف على الكلام الموجودة في نظام جهازك. التطبيق بيسجّل الصوت لغرض تحويله لنص بس، والصوت مش بيتخزن عند التطبيق بعد التحويل. حسب إعدادات جهازك، خدمة التعرّف على الكلام قد تعالج الصوت عند مزوّد النظام (زي جوجل) — ده بيحصل من نظام التشغيل مش من عندنا.',
      ],
      'en': [
        'Voice entry uses the speech recognition service built into your device\'s operating system. The app records audio only to turn it into text, and does not keep the audio afterwards. Depending on your device settings, that speech service may process the audio with the system provider (for example Google). That processing happens through the operating system, not through us.',
      ],
      'fr': [
        'La saisie vocale utilise le service de reconnaissance vocale intégré au système de votre appareil. L\'application enregistre l\'audio uniquement pour le transformer en texte et ne le conserve pas ensuite. Selon les réglages de votre appareil, ce service peut traiter l\'audio chez le fournisseur du système (par exemple Google). Ce traitement passe par le système d\'exploitation, pas par nous.',
      ],
      'de': [
        'Die Spracheingabe nutzt den Spracherkennungsdienst deines Betriebssystems. Die App nimmt Audio nur auf, um es in Text umzuwandeln, und behält es danach nicht. Je nach Geräteeinstellungen kann dieser Dienst das Audio beim Systemanbieter (zum Beispiel Google) verarbeiten. Das läuft über das Betriebssystem, nicht über uns.',
      ],
      'it': [
        'L\'inserimento vocale usa il servizio di riconoscimento vocale del sistema del tuo dispositivo. L\'app registra l\'audio solo per trasformarlo in testo e non lo conserva dopo. A seconda delle impostazioni del dispositivo, quel servizio può elaborare l\'audio presso il fornitore di sistema (per esempio Google). L\'elaborazione avviene tramite il sistema operativo, non tramite noi.',
      ],
      'zh': [
        '语音输入使用你设备系统中内置的语音识别服务。应用录制音频只用于转换成文字，之后不会保存音频。根据你设备的设置，该服务可能会在系统提供方（例如 Google）处处理音频。这一处理由操作系统完成，不经过我们。',
      ],
      'ja': [
        '音声入力は端末のオペレーティングシステムに組み込まれた音声認識サービスを使います。アプリは音声をテキストに変換するためだけに録音し、その後は保持しません。端末の設定によっては、そのサービスがシステム提供元（Google など）で音声を処理することがあります。この処理はオペレーティングシステムによるもので、当方を通りません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الإشعارات',
      'en': 'Notifications',
      'fr': 'Notifications',
      'de': 'Benachrichtigungen',
      'it': 'Notifiche',
      'zh': '通知',
      'ja': '通知',
    },
    p: {
      'ar': [
        'التذكيرات والإشعارات بتتجدول محلياً على جهازك. مفيش إشعارات بتيجي من سيرفر بتاعنا.',
      ],
      'en': [
        'Reminders and notifications are scheduled locally on your device. No notification comes from a server of ours.',
      ],
      'fr': [
        'Les rappels et notifications sont programmés localement sur votre appareil. Aucune notification ne provient d\'un serveur nous appartenant.',
      ],
      'de': [
        'Erinnerungen und Benachrichtigungen werden lokal auf deinem Gerät geplant. Keine Benachrichtigung kommt von einem Server von uns.',
      ],
      'it': [
        'Promemoria e notifiche sono programmati localmente sul dispositivo. Nessuna notifica arriva da un nostro server.',
      ],
      'zh': [
        '提醒和通知都在你的设备上本地安排。没有任何通知来自我们的服务器。',
      ],
      'ja': [
        'リマインダーと通知は端末上でローカルに設定されます。当方のサーバーから通知が届くことはありません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'اللي إحنا مش بنعمله',
      'en': 'What we never do',
      'fr': 'Ce que nous ne faisons jamais',
      'de': 'Was wir nie tun',
      'it': 'Cosa non facciamo mai',
      'zh': '我们绝不会做的事',
      'ja': '当方が決して行わないこと',
    },
    p: {
      'ar': [
        'مفيش سيرفر بتاعنا بيستقبل بياناتك · مفيش تحليلات أو تتبّع للاستخدام · مفيش إعلانات · مفيش بيع أو تأجير أو مشاركة لبياناتك مع أي طرف · مفيش جمع لجهات الاتصال أو الموقع أو معرّفات الإعلانات.',
      ],
      'en': [
        'We run no server that receives your data · no analytics or usage tracking · no advertising · we never sell, rent or share your data with anyone · we do not collect your contacts, location or advertising identifiers.',
      ],
      'fr': [
        'Aucun serveur nous appartenant ne reçoit vos données · aucune analyse ni suivi d\'usage · aucune publicité · nous ne vendons, louons ni partageons jamais vos données · nous ne collectons ni vos contacts, ni votre position, ni vos identifiants publicitaires.',
      ],
      'de': [
        'Kein Server von uns erhält deine Daten · keine Analyse und kein Nutzungs-Tracking · keine Werbung · wir verkaufen, vermieten oder teilen deine Daten niemals · wir sammeln weder Kontakte noch Standort noch Werbe-IDs.',
      ],
      'it': [
        'Nessun nostro server riceve i tuoi dati · nessuna analisi o tracciamento dell\'uso · nessuna pubblicità · non vendiamo, affittiamo o condividiamo mai i tuoi dati · non raccogliamo contatti, posizione o identificatori pubblicitari.',
      ],
      'zh': [
        '没有我们的服务器接收你的数据 · 没有分析或使用追踪 · 没有广告 · 我们绝不出售、出租或分享你的数据 · 我们不收集你的联系人、位置或广告标识符。',
      ],
      'ja': [
        '当方のサーバーがデータを受け取ることはありません · 解析や利用状況の追跡は行いません · 広告はありません · データを販売、貸与、共有することはありません · 連絡先、位置情報、広告 ID を収集しません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'أطراف تالتة',
      'en': 'Third parties',
      'fr': 'Tiers',
      'de': 'Dritte',
      'it': 'Terze parti',
      'zh': '第三方',
      'ja': '第三者',
    },
    p: {
      'ar': [
        'جوجل: لتسجيل الدخول والنسخة على درايف، بس لو انت فعّلت الخاصية دي. وخدمة التعرّف على الكلام في نظام جهازك، بس لو استخدمت الإدخال بالصوت. غير كده التطبيق مش بيتصل بأي خدمة تانية.',
      ],
      'en': [
        'Google: for sign-in and the Drive backup, and only if you turn that feature on. Your device\'s speech recognition service: only if you use voice entry. Beyond that the app does not talk to any other service.',
      ],
      'fr': [
        'Google : pour la connexion et la sauvegarde Drive, et uniquement si vous activez cette fonction. Le service de reconnaissance vocale de votre appareil : uniquement si vous utilisez la saisie vocale. En dehors de cela, l\'application ne communique avec aucun autre service.',
      ],
      'de': [
        'Google: für Anmeldung und Drive-Sicherung, und nur wenn du diese Funktion aktivierst. Der Spracherkennungsdienst deines Geräts: nur wenn du die Spracheingabe nutzt. Darüber hinaus spricht die App mit keinem anderen Dienst.',
      ],
      'it': [
        'Google: per l\'accesso e il backup su Drive, e solo se attivi questa funzione. Il servizio di riconoscimento vocale del dispositivo: solo se usi l\'inserimento vocale. A parte questo l\'app non comunica con nessun altro servizio.',
      ],
      'zh': [
        'Google：用于登录和云端硬盘备份，且只有在你开启该功能时。设备自带的语音识别服务：仅在你使用语音输入时。除此之外，应用不与其他任何服务通信。',
      ],
      'ja': [
        'Google：ログインとドライブへのバックアップのため、かつあなたがその機能を有効にした場合のみ。端末の音声認識サービス：音声入力を使った場合のみ。それ以外でアプリが他のサービスと通信することはありません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الأمان',
      'en': 'Security',
      'fr': 'Sécurité',
      'de': 'Sicherheit',
      'it': 'Sicurezza',
      'zh': '安全',
      'ja': 'セキュリティ',
    },
    p: {
      'ar': [
        'النسخ على درايف مشفّرة، والتطبيق ممكن يتقفل ببصمة أو PIN. مفيش نظام آمن 100%، فحافظ على كلمة سر النسخة وعلى قفل جهازك.',
      ],
      'en': [
        'Drive backups are encrypted, and the app can be locked with a fingerprint or PIN. No system is completely secure, so keep your backup password and your device lock safe.',
      ],
      'fr': [
        'Les sauvegardes Drive sont chiffrées, et l\'application peut être verrouillée par empreinte ou code PIN. Aucun système n\'est sûr à 100 %, gardez donc votre mot de passe de sauvegarde et le verrouillage de votre appareil en sécurité.',
      ],
      'de': [
        'Drive-Sicherungen sind verschlüsselt, und die App kann per Fingerabdruck oder PIN gesperrt werden. Kein System ist zu 100 % sicher, bewahre deshalb dein Sicherungspasswort und deine Gerätesperre gut auf.',
      ],
      'it': [
        'I backup su Drive sono cifrati e l\'app può essere bloccata con impronta o PIN. Nessun sistema è sicuro al 100%, quindi conserva con cura la password del backup e il blocco del dispositivo.',
      ],
      'zh': [
        '云端硬盘备份是加密的，应用也可以用指纹或 PIN 锁定。没有系统是 100% 安全的，请妥善保管你的备份密码和设备锁。',
      ],
      'ja': [
        'ドライブへのバックアップは暗号化され、アプリは指紋や PIN でロックできます。完全に安全なシステムはありません。バックアップのパスワードと端末のロックは大切に保管してください。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'حقوقك ومسح البيانات',
      'en': 'Your choices and deleting data',
      'fr': 'Vos choix et la suppression des données',
      'de': 'Deine Rechte und das Löschen von Daten',
      'it': 'Le tue scelte e la cancellazione dei dati',
      'zh': '你的选择与删除数据',
      'ja': 'あなたの選択とデータの削除',
    },
    p: {
      'ar': [
        'تقدر تعدّل أو تمسح أي عملية، تمسح أي نسخة من درايف (بعد إدخال كلمة سرها)، تسجّل خروج من جوجل، أو تمسح كل حاجة بمسح بيانات التطبيق أو إلغاء تثبيته. إحنا مش محتفظين بأي نسخة عندنا عشان نمسحها.',
      ],
      'en': [
        'You can edit or delete any entry, delete any Drive backup (after entering its password), sign out of Google, or erase everything by clearing the app\'s data or uninstalling it. We hold no copy on our side to delete.',
      ],
      'fr': [
        'Vous pouvez modifier ou supprimer n\'importe quelle opération, supprimer n\'importe quelle sauvegarde Drive (après avoir saisi son mot de passe), vous déconnecter de Google, ou tout effacer en vidant les données de l\'application ou en la désinstallant. Nous ne détenons aucune copie de notre côté à supprimer.',
      ],
      'de': [
        'Du kannst jeden Eintrag bearbeiten oder löschen, jede Drive-Sicherung löschen (nach Eingabe ihres Passworts), dich von Google abmelden oder alles löschen, indem du die App-Daten leerst oder die App deinstallierst. Bei uns liegt keine Kopie, die gelöscht werden müsste.',
      ],
      'it': [
        'Puoi modificare o eliminare qualsiasi operazione, eliminare qualsiasi backup su Drive (dopo aver inserito la sua password), disconnetterti da Google, oppure cancellare tutto svuotando i dati dell\'app o disinstallandola. Non conserviamo nessuna copia dalla nostra parte da cancellare.',
      ],
      'zh': [
        '你可以编辑或删除任何一笔记录、删除任意云端硬盘备份（需输入其密码）、退出 Google 登录，或者通过清除应用数据或卸载应用来删除全部内容。我们这边没有保存任何副本需要删除。',
      ],
      'ja': [
        'どの記録も編集・削除でき、ドライブ上の任意のバックアップを削除でき（パスワードの入力が必要）、Google からログアウトでき、アプリのデータ消去やアンインストールですべてを削除できます。当方に削除すべきコピーはありません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الأطفال',
      'en': 'Children',
      'fr': 'Enfants',
      'de': 'Kinder',
      'it': 'Bambini',
      'zh': '儿童',
      'ja': '子どもについて',
    },
    p: {
      'ar': [
        'التطبيق مش موجّه للأطفال تحت 13 سنة، ومش بنجمع بيانات عنهم عن قصد.',
      ],
      'en': [
        'The app is not directed to children under 13, and we do not knowingly collect data about them.',
      ],
      'fr': [
        'L\'application ne s\'adresse pas aux enfants de moins de 13 ans et nous ne collectons pas sciemment de données à leur sujet.',
      ],
      'de': [
        'Die App richtet sich nicht an Kinder unter 13 Jahren, und wir erheben wissentlich keine Daten über sie.',
      ],
      'it': [
        'L\'app non è rivolta a bambini sotto i 13 anni e non raccogliamo consapevolmente dati che li riguardano.',
      ],
      'zh': [
        '本应用不面向 13 岁以下的儿童，我们也不会在知情的情况下收集他们的数据。',
      ],
      'ja': [
        '本アプリは 13 歳未満の子どもを対象としておらず、子どもに関するデータを意図的に収集することはありません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'تغييرات على السياسة',
      'en': 'Changes to this policy',
      'fr': 'Modifications de cette politique',
      'de': 'Änderungen dieser Richtlinie',
      'it': 'Modifiche a questa informativa',
      'zh': '本政策的变更',
      'ja': 'このポリシーの変更',
    },
    p: {
      'ar': [
        'لو السياسة اتغيّرت بشكل مؤثر، بنرفع رقم إصدار السياسة، والتطبيق بيطلب موافقتك تاني عند أول فتح. تاريخ آخر تحديث مكتوب في أول الصفحة.',
      ],
      'en': [
        'If the policy changes in a meaningful way we raise the policy version number, and the app asks for your agreement again the next time it opens. The last-updated date is at the top of this page.',
      ],
      'fr': [
        'Si la politique change de manière significative, nous augmentons le numéro de version, et l\'application vous demande à nouveau votre accord à la prochaine ouverture. La date de dernière mise à jour figure en haut de cette page.',
      ],
      'de': [
        'Ändert sich die Richtlinie wesentlich, erhöhen wir die Versionsnummer, und die App fragt beim nächsten Öffnen erneut nach deiner Zustimmung. Das Datum der letzten Aktualisierung steht oben auf dieser Seite.',
      ],
      'it': [
        'Se l\'informativa cambia in modo rilevante alziamo il numero di versione e l\'app ti chiede di nuovo il consenso alla successiva apertura. La data dell\'ultimo aggiornamento è in cima a questa pagina.',
      ],
      'zh': [
        '如果政策发生实质性变化，我们会提高版本号，应用会在下次打开时再次征求你的同意。最后更新日期写在本页顶部。',
      ],
      'ja': [
        'ポリシーに重要な変更がある場合はバージョン番号を上げ、次回起動時に改めて同意を求めます。最終更新日はこのページの上部に記載しています。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'التواصل',
      'en': 'Contact',
      'fr': 'Contact',
      'de': 'Kontakt',
      'it': 'Contatti',
      'zh': '联系方式',
      'ja': 'お問い合わせ',
    },
    p: {
      'ar': [
        'لأي سؤال عن الخصوصية أو لطلب مسح بيانات: mena.yoosef2025@gmail.com',
      ],
      'en': [
        'For any privacy question or a deletion request: mena.yoosef2025@gmail.com',
      ],
      'fr': [
        'Pour toute question de confidentialité ou une demande de suppression : mena.yoosef2025@gmail.com',
      ],
      'de': [
        'Bei Fragen zum Datenschutz oder für eine Löschanfrage: mena.yoosef2025@gmail.com',
      ],
      'it': [
        'Per qualsiasi domanda sulla privacy o per una richiesta di cancellazione: mena.yoosef2025@gmail.com',
      ],
      'zh': [
        '任何隐私问题或删除请求：mena.yoosef2025@gmail.com',
      ],
      'ja': [
        'プライバシーに関するご質問や削除のご依頼：mena.yoosef2025@gmail.com',
      ],
    },
  ),
];

const List<LegalSection> termsSections = [
  LegalSection(
    t: {
      'ar': 'الموافقة',
      'en': 'Acceptance',
      'fr': 'Acceptation',
      'de': 'Zustimmung',
      'it': 'Accettazione',
      'zh': '接受条款',
      'ja': '同意について',
    },
    p: {
      'ar': [
        'باستخدامك التطبيق انت موافق على الشروط دي وعلى سياسة الخصوصية. لو مش موافق، متستخدمش التطبيق.',
      ],
      'en': [
        'By using the app you agree to these terms and to the privacy policy. If you do not agree, please do not use the app.',
      ],
      'fr': [
        'En utilisant l\'application, vous acceptez ces conditions et la politique de confidentialité. Si vous n\'êtes pas d\'accord, veuillez ne pas utiliser l\'application.',
      ],
      'de': [
        'Mit der Nutzung der App stimmst du diesen Bedingungen und der Datenschutzrichtlinie zu. Wenn du nicht einverstanden bist, nutze die App bitte nicht.',
      ],
      'it': [
        'Usando l\'app accetti questi termini e l\'informativa sulla privacy. Se non sei d\'accordo, non usare l\'app.',
      ],
      'zh': [
        '使用本应用即表示你同意这些条款和隐私政策。如果你不同意，请不要使用本应用。',
      ],
      'ja': [
        '本アプリを使用することで、本規約とプライバシーポリシーに同意したものとみなされます。同意いただけない場合は本アプリを使用しないでください。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'رخصة الاستخدام',
      'en': 'Licence to use',
      'fr': 'Licence d\'utilisation',
      'de': 'Nutzungslizenz',
      'it': 'Licenza d\'uso',
      'zh': '使用许可',
      'ja': '使用許諾',
    },
    p: {
      'ar': [
        'بنمنحك رخصة شخصية، غير حصرية، وغير قابلة للتحويل، تستخدم بيها التطبيق على أجهزتك لغرضك الشخصي. ممنوع تبيع التطبيق أو توزّعه أو تعمل منه نسخة تجارية من غير إذن كتابي.',
      ],
      'en': [
        'You get a personal, non-exclusive, non-transferable licence to use the app on your own devices for your own purposes. You may not sell, redistribute or commercially exploit the app without written permission.',
      ],
      'fr': [
        'Vous obtenez une licence personnelle, non exclusive et non transférable pour utiliser l\'application sur vos appareils pour vos propres besoins. Vous ne pouvez pas vendre, redistribuer ou exploiter commercialement l\'application sans autorisation écrite.',
      ],
      'de': [
        'Du erhältst eine persönliche, nicht exklusive und nicht übertragbare Lizenz, die App für eigene Zwecke auf deinen Geräten zu nutzen. Ohne schriftliche Erlaubnis darfst du die App nicht verkaufen, weitergeben oder kommerziell verwerten.',
      ],
      'it': [
        'Ottieni una licenza personale, non esclusiva e non trasferibile per usare l\'app sui tuoi dispositivi per i tuoi scopi. Non puoi vendere, ridistribuire o sfruttare commercialmente l\'app senza autorizzazione scritta.',
      ],
      'zh': [
        '你获得一项个人、非独占、不可转让的许可，可以在你自己的设备上为个人目的使用本应用。未经书面许可，你不得出售、再分发或将本应用用于商业目的。',
      ],
      'ja': [
        'あなたは、ご自身の目的のためにご自身の端末で本アプリを使用する、個人的・非独占的・譲渡不可のライセンスを得ます。書面による許可なく、本アプリを販売、再配布、または商業的に利用することはできません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'بياناتك والنسخ الاحتياطي',
      'en': 'Your data and backups',
      'fr': 'Vos données et vos sauvegardes',
      'de': 'Deine Daten und Sicherungen',
      'it': 'I tuoi dati e i backup',
      'zh': '你的数据与备份',
      'ja': 'データとバックアップ',
    },
    p: {
      'ar': [
        'البيانات بتاعتك ومسؤوليتك. التطبيق بيساعدك تعمل نسخ، لكن الحفاظ على نسخة سليمة مسؤوليتك انت.',
        'كلمة سر النسخة مفيش طريقة استرجاعها. لو نسيتها، النسخ المشفّرة مش هتفتح ومحدش يقدر يساعدك في ده.',
        'لو مقفّلش النسخ التلقائي أو اليدوي، ممكن تفقد بياناتك لو الجهاز اتكسر أو التطبيق اتمسح.',
      ],
      'en': [
        'Your data belongs to you and is your responsibility. The app helps you make backups, but keeping a working copy is your job.',
        'A backup password cannot be recovered. If you forget it, the encrypted backups cannot be opened and nobody can help you with that.',
        'If you do not make backups, you can lose your data if the device is lost, damaged or the app is uninstalled.',
      ],
      'fr': [
        'Vos données vous appartiennent et relèvent de votre responsabilité. L\'application vous aide à faire des sauvegardes, mais en conserver une copie utilisable vous revient.',
        'Un mot de passe de sauvegarde ne peut pas être récupéré. Si vous l\'oubliez, les sauvegardes chiffrées ne peuvent pas être ouvertes et personne ne peut vous aider.',
        'Si vous ne faites pas de sauvegardes, vous pouvez perdre vos données en cas de perte ou de dommage de l\'appareil, ou de désinstallation de l\'application.',
      ],
      'de': [
        'Deine Daten gehören dir und liegen in deiner Verantwortung. Die App hilft dir beim Sichern, aber eine nutzbare Kopie aufzubewahren ist deine Aufgabe.',
        'Ein Sicherungspasswort kann nicht wiederhergestellt werden. Wenn du es vergisst, lassen sich die verschlüsselten Sicherungen nicht öffnen, und niemand kann dir dabei helfen.',
        'Wenn du keine Sicherungen erstellst, kannst du deine Daten verlieren, wenn das Gerät verloren geht, beschädigt wird oder die App deinstalliert wird.',
      ],
      'it': [
        'I tuoi dati sono tuoi e sono sotto la tua responsabilità. L\'app ti aiuta a fare backup, ma conservarne una copia utilizzabile spetta a te.',
        'La password di un backup non può essere recuperata. Se la dimentichi, i backup cifrati non si possono aprire e nessuno può aiutarti.',
        'Se non fai backup, puoi perdere i dati se il dispositivo viene perso o danneggiato o se l\'app viene disinstallata.',
      ],
      'zh': [
        '你的数据属于你，也由你负责。应用会帮你做备份，但保存一份可用的副本是你的责任。',
        '备份密码无法找回。如果你忘记了，加密备份就无法打开，也没有人能帮你。',
        '如果你不做备份，当设备丢失、损坏或应用被卸载时，你可能会丢失数据。',
      ],
      'ja': [
        'あなたのデータはあなたのものであり、管理もあなたの責任です。アプリはバックアップを支援しますが、使用可能なコピーを保管するのはあなたの役割です。',
        'バックアップのパスワードは復元できません。忘れた場合、暗号化されたバックアップを開くことはできず、当方もお手伝いできません。',
        'バックアップを作成しない場合、端末の紛失・破損やアプリのアンインストールによってデータを失う可能性があります。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'الاستخدام المقبول',
      'en': 'Acceptable use',
      'fr': 'Usage acceptable',
      'de': 'Zulässige Nutzung',
      'it': 'Uso consentito',
      'zh': '可接受的使用',
      'ja': '許容される利用',
    },
    p: {
      'ar': [
        'تستخدم التطبيق بشكل قانوني وبس. ممنوع تحاول تعطّله أو تعمل هندسة عكسية له بغرض إعادة التوزيع أو إزالة حقوق المطوّر.',
      ],
      'en': [
        'Use the app lawfully. Do not attempt to break it, or reverse-engineer it in order to redistribute it or remove the developer\'s notices.',
      ],
      'fr': [
        'Utilisez l\'application de manière légale. Ne tentez pas de la contourner, ni de la décompiler pour la redistribuer ou retirer les mentions du développeur.',
      ],
      'de': [
        'Nutze die App nur rechtmäßig. Versuche nicht, sie zu umgehen oder zurückzuentwickeln, um sie weiterzugeben oder Hinweise des Entwicklers zu entfernen.',
      ],
      'it': [
        'Usa l\'app in modo lecito. Non tentare di aggirarla o di decompilarla per ridistribuirla o rimuovere le note dello sviluppatore.',
      ],
      'zh': [
        '请合法使用本应用。不要试图破坏它，也不要为了再分发或去除开发者声明而对其进行逆向工程。',
      ],
      'ja': [
        '本アプリは法令に従って使用してください。再配布や開発者の表示の削除を目的として、回避やリバースエンジニアリングを試みないでください。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'مفيش ضمان',
      'en': 'No warranty',
      'fr': 'Absence de garantie',
      'de': 'Keine Gewährleistung',
      'it': 'Nessuna garanzia',
      'zh': '无担保',
      'ja': '保証の否認',
    },
    p: {
      'ar': [
        'التطبيق بيتقدّم «زي ما هو». تحليل الرسائل والأرقام والتقارير ممكن يكون فيه أخطاء، والبرنامج مش بديل عن استشارة مالية أو محاسبية. راجع أرقامك قبل ما تعتمد عليها في أي قرار.',
        'بنحاول نخلي التطبيق شغال على أكتر أجهزة ممكنة، لكن مش بنضمن إنه هيشتغل من غير أخطاء أو توقّف على كل جهاز أو نسخة أندرويد.',
      ],
      'en': [
        'The app is provided as is. Message parsing, amounts and reports can contain mistakes, and the app is not a substitute for financial or accounting advice. Check your figures before relying on them.',
        'We try to keep the app working on as many devices as possible, but we do not guarantee it will run without errors or interruptions on every device or Android version.',
      ],
      'fr': [
        'L\'application est fournie telle quelle. L\'analyse des messages, les montants et les rapports peuvent contenir des erreurs, et l\'application ne remplace pas un conseil financier ou comptable. Vérifiez vos chiffres avant de vous y fier.',
        'Nous faisons de notre mieux pour que l\'application fonctionne sur le plus grand nombre d\'appareils possible, mais nous ne garantissons pas qu\'elle fonctionnera sans erreur ni interruption sur chaque appareil ou version d\'Android.',
      ],
      'de': [
        'Die App wird so bereitgestellt, wie sie ist. Nachrichtenauswertung, Beträge und Berichte können Fehler enthalten, und die App ersetzt keine Finanz- oder Buchhaltungsberatung. Prüfe deine Zahlen, bevor du dich darauf verlässt.',
        'Wir bemühen uns, die App auf möglichst vielen Geräten lauffähig zu halten, garantieren aber nicht, dass sie auf jedem Gerät und jeder Android-Version fehlerfrei und ohne Unterbrechung läuft.',
      ],
      'it': [
        'L\'app è fornita così com\'è. L\'analisi dei messaggi, gli importi e i report possono contenere errori e l\'app non sostituisce una consulenza finanziaria o contabile. Controlla i tuoi numeri prima di affidarti ad essi.',
        'Facciamo il possibile perché l\'app funzioni sul maggior numero di dispositivi, ma non garantiamo che funzioni senza errori o interruzioni su ogni dispositivo o versione di Android.',
      ],
      'zh': [
        '本应用按“现状”提供。短信解析、金额和报告可能存在错误，本应用不能替代财务或会计建议。在依赖这些数字之前请自行核对。',
        '我们尽量让应用在更多设备上正常运行，但不保证它在每台设备或每个 Android 版本上都没有错误或中断。',
      ],
      'ja': [
        '本アプリは現状のまま提供されます。メッセージの解析、金額、レポートには誤りが含まれることがあり、本アプリは金融・会計上の助言の代わりにはなりません。依拠する前にご自身で数字を確認してください。',
        'できるだけ多くの端末で動作するよう努めていますが、すべての端末や Android のバージョンでエラーや中断なく動作することを保証するものではありません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'حدود المسؤولية',
      'en': 'Limitation of liability',
      'fr': 'Limitation de responsabilité',
      'de': 'Haftungsbeschränkung',
      'it': 'Limitazione di responsabilità',
      'zh': '责任限制',
      'ja': '責任の制限',
    },
    p: {
      'ar': [
        'بالحد اللي بيسمح بيه القانون، المطوّر مش مسؤول عن أي خسارة غير مباشرة أو تبعية، ولا عن فقد بيانات أو أرباح، نتيجة استخدام التطبيق أو عدم القدرة على استخدامه.',
      ],
      'en': [
        'To the extent the law allows, the developer is not liable for any indirect or consequential loss, or for lost data or profits, arising from using the app or being unable to use it.',
      ],
      'fr': [
        'Dans la mesure permise par la loi, le développeur n\'est pas responsable des pertes indirectes ou consécutives, ni des données ou bénéfices perdus, résultant de l\'utilisation ou de l\'impossibilité d\'utiliser l\'application.',
      ],
      'de': [
        'Soweit gesetzlich zulässig, haftet der Entwickler nicht für mittelbare Schäden oder Folgeschäden, verlorene Daten oder entgangene Gewinne, die aus der Nutzung oder der Unmöglichkeit der Nutzung der App entstehen.',
      ],
      'it': [
        'Nella misura consentita dalla legge, lo sviluppatore non è responsabile per perdite indirette o consequenziali, né per dati o profitti persi, derivanti dall\'uso o dall\'impossibilità di usare l\'app.',
      ],
      'zh': [
        '在法律允许的范围内，开发者不对因使用或无法使用本应用而产生的间接或后果性损失、数据或利润损失承担责任。',
      ],
      'ja': [
        '法律で認められる範囲で、開発者は本アプリの使用または使用不能に起因する間接的・結果的損害、データや利益の損失について責任を負いません。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'تغييرات على التطبيق والشروط',
      'en': 'Changes to the app and these terms',
      'fr': 'Modifications de l\'application et des conditions',
      'de': 'Änderungen an der App und diesen Bedingungen',
      'it': 'Modifiche all\'app e ai termini',
      'zh': '应用与条款的变更',
      'ja': 'アプリと規約の変更',
    },
    p: {
      'ar': [
        'ممكن نضيف أو نغيّر ميزات، وممكن نوقف ميزة أو التطبيق نفسه. لو الشروط اتغيّرت بشكل مؤثر بنرفع رقم الإصدار، والاستمرار في الاستخدام بعد التغيير معناه إنك موافق على النسخة الجديدة.',
      ],
      'en': [
        'We may add or change features, and may stop a feature or the app itself. If these terms change in a meaningful way we raise the version number, and continuing to use the app after a change means you accept the new version.',
      ],
      'fr': [
        'Nous pouvons ajouter ou modifier des fonctionnalités, et arrêter une fonctionnalité ou l\'application elle-même. Si ces conditions changent de manière significative, nous augmentons le numéro de version, et continuer à utiliser l\'application après un changement vaut acceptation de la nouvelle version.',
      ],
      'de': [
        'Wir können Funktionen hinzufügen oder ändern und eine Funktion oder die App selbst einstellen. Ändern sich diese Bedingungen wesentlich, erhöhen wir die Versionsnummer; wer die App danach weiter nutzt, akzeptiert die neue Version.',
      ],
      'it': [
        'Possiamo aggiungere o modificare funzioni e possiamo interrompere una funzione o l\'app stessa. Se questi termini cambiano in modo rilevante alziamo il numero di versione, e continuare a usare l\'app dopo la modifica significa accettare la nuova versione.',
      ],
      'zh': [
        '我们可能会增加或修改功能，也可能停止某项功能或整个应用。如果这些条款发生实质性变化，我们会提高版本号；变更后继续使用应用即表示接受新版本。',
      ],
      'ja': [
        '機能の追加や変更、機能またはアプリ自体の提供終了を行うことがあります。本規約に重要な変更がある場合はバージョン番号を上げ、変更後もアプリを使い続けた場合は新しい版に同意したものとみなします。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'القانون الواجب التطبيق',
      'en': 'Governing law',
      'fr': 'Droit applicable',
      'de': 'Anwendbares Recht',
      'it': 'Legge applicabile',
      'zh': '适用法律',
      'ja': '準拠法',
    },
    p: {
      'ar': [
        'الشروط دي تخضع لقوانين جمهورية مصر العربية.',
      ],
      'en': [
        'These terms are governed by the laws of the Arab Republic of Egypt.',
      ],
      'fr': [
        'Ces conditions sont régies par les lois de la République arabe d\'Égypte.',
      ],
      'de': [
        'Diese Bedingungen unterliegen den Gesetzen der Arabischen Republik Ägypten.',
      ],
      'it': [
        'Questi termini sono regolati dalle leggi della Repubblica Araba d\'Egitto.',
      ],
      'zh': [
        '这些条款受阿拉伯埃及共和国法律管辖。',
      ],
      'ja': [
        '本規約はアラブ共和国エジプトの法律に準拠します。',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'التواصل',
      'en': 'Contact',
      'fr': 'Contact',
      'de': 'Kontakt',
      'it': 'Contatti',
      'zh': '联系方式',
      'ja': 'お問い合わせ',
    },
    p: {
      'ar': [
        'لأي سؤال عن الشروط: mena.yoosef2025@gmail.com',
      ],
      'en': [
        'For any question about these terms: mena.yoosef2025@gmail.com',
      ],
      'fr': [
        'Pour toute question sur ces conditions : mena.yoosef2025@gmail.com',
      ],
      'de': [
        'Bei Fragen zu diesen Bedingungen: mena.yoosef2025@gmail.com',
      ],
      'it': [
        'Per qualsiasi domanda su questi termini: mena.yoosef2025@gmail.com',
      ],
      'zh': [
        '关于这些条款的任何问题：mena.yoosef2025@gmail.com',
      ],
      'ja': [
        '本規約に関するご質問：mena.yoosef2025@gmail.com',
      ],
    },
  ),
];
