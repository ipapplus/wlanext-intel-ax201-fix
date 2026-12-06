# إصلاح تسرب ذاكرة wlanext.exe مع Intel AX201

عند اختبار تعريف Intel Wi-Fi `24.80.0.2`، نمت الذاكرة الخاصة لعملية `wlanext.exe` أثناء تحميل امتداد `IntelIHVRouter14.dll`. اختفت العملية عند تعطيل تسجيل الامتداد، وعادت مع نمو الذاكرة عند استرجاعه. بعد تطبيق المعالجة، بقيت العملية غائبة طوال اختبار مدته عشر دقائق، واستمر اتصال Wi-Fi.

السكربت مخصص لبطاقة Intel AX201 بمعرّف العتاد `PCI\VEN_8086&DEV_51F0&SUBSYS_00748086`. يحفظ قيمة تسجيل الامتداد الأصلية ويعيد تشغيل خدمة WLAN AutoConfig. قد ينقطع Wi-Fi لثوانٍ. بعض ميزات Intel الخاصة قد تعتمد على الامتداد، وقد يعيد تحديث التعريف تسجيله.

## التشغيل بعد تثبيت ويندوز

1. ثبّت تعريف Wi-Fi.
2. نزّل `Fix-WlanExt.ps1` وافتح Windows PowerShell كمسؤول في المجلد الموجود فيه الملف.
3. عاين التغيير باستخدام `-WhatIf` ثم نفّذ الأمر بدونه إذا ظهرت البطاقة المتوقعة.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1 -WhatIf
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1
```

## استرجاع الإعداد الأصلي

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1 -Restore
```

للتحقق بعد عودة الاتصال، شغّل `netsh wlan show drivers` وتأكد من غياب مسار امتداد Intel، ثم افحص وجود العملية باستخدام `Get-Process wlanext -ErrorAction SilentlyContinue`.

