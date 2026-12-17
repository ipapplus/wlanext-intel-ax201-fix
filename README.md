# Workaround for the Intel AX wlanext.exe memory leak

## العربي

حل مؤقت لتسرب ذاكرة `wlanext.exe` مع كروت Intel AX مثل AX201 وAX210 وAX211. التسرب موجود في تعريفات الواي فاي من 2024 وطالع، وكل تحديث للتعريف يرجّع تسجيل إضافة Intel من جديد فيرجع التسريب معه.

السكربت يحفظ تسجيل الإضافة الأصلي، ويعطّل تحميلها، ويعيد تشغيل خدمة WLAN AutoConfig. الواي فاي ممكن يفصل لحظات ويرجع، وبعض مزايا Intel ممكن تعتمد على الإضافة ذي.

بعد أي تحديث لتعريف الواي فاي، شغّل السكربت من جديد. النسخة الحالية تتعامل مع وجود التسجيل الأصلي والنسخة الاحتياطية معًا، وتقبل أي ملف `IntelIHVRouter*.dll`.

### الاستخدام

1. ثبّت تعريف الواي فاي.
2. نزّل `Fix-WlanExt.ps1` و`Fix-WlanExt.bat` في نفس المجلد.
3. شغّل `Fix-WlanExt.bat`، وهو يطلب صلاحيات المسؤول ويطبق الحل.

للمعاينة قبل التطبيق أو للتراجع:

```bat
Fix-WlanExt.bat -WhatIf
Fix-WlanExt.bat -Restore
```

---

## English

Workaround for the `wlanext.exe` memory leak with Intel AX cards such as the AX201, AX210 and AX211. The leak is present in Intel Wi-Fi drivers from 2024 onward, and every driver update registers the Intel extension again, bringing the leak back with it.

The script finds Intel Wi-Fi adapters with the extension registered. It saves the original extension registration, disables loading the extension, and restarts WLAN AutoConfig. Wi-Fi may briefly disconnect, and Intel-specific features may depend on the extension.

Run the script again after every Wi-Fi driver update. The current version handles the original registration and the backup existing at the same time, and accepts any `IntelIHVRouter*.dll` file.

### Usage

1. Install the Wi-Fi driver.
2. Download `Fix-WlanExt.ps1` and `Fix-WlanExt.bat` into the same folder.
3. Double-click `Fix-WlanExt.bat`. It requests administrator rights, then applies the workaround.

To preview the change first, or to restore the original registration:

```bat
Fix-WlanExt.bat -WhatIf
Fix-WlanExt.bat -Restore
```

Or run the PowerShell script directly from an administrator PowerShell window in the folder containing the script:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1 -WhatIf
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1
```

## Task Manager capture

Windows Task Manager shows the Windows Wireless LAN 802.11 Extensibility Framework process using 756.4 MB of memory.

![Task Manager showing the wireless LAN extensibility process using 756.4 MB of memory](images/wlanext-task-manager.jpg)

## Verify the workaround

After Wi-Fi reconnects, check that `netsh wlan show drivers` no longer lists the Intel extension path. Use the second command to check whether the process is running. An empty result means it is absent.

```powershell
netsh wlan show drivers
Get-Process wlanext -ErrorAction SilentlyContinue
```

## Restore the original registration

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1 -Restore
```
