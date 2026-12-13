# Workaround for the Intel AX201 wlanext.exe memory leak

## العربي

حل مؤقت لتسرب ذاكرة `wlanext.exe` مع كرت Intel AX201 وتعريف Wi-Fi إصدار `24.80.0.2`. العملية تستهلك الذاكرة وتزيد مع الوقت وهي مشغّلة `IntelIHVRouter14.dll`.

السكربت يحفظ تسجيل الإضافة الأصلي، ويعطّل تحميلها، ويعيد تشغيل خدمة WLAN AutoConfig. الواي فاي ممكن يفصل لحظات ويرجع، وبعض مزايا Intel ممكن تعتمد على الإضافة ذي. وتحديث التعريف ممكن يرجّع تسجيلها من جديد.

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
On a system running Intel Wi-Fi driver `24.80.0.2`, the private memory used by `wlanext.exe` grew while it hosted `IntelIHVRouter14.dll`. The process exited when the extension registration was disabled. Restoring the registration brought the process back and memory usage started climbing again. After reapplying the workaround, the process stayed absent throughout a 10-minute test and Wi-Fi remained connected.

The script targets the Intel AX201 with hardware ID `PCI\VEN_8086&DEV_51F0&SUBSYS_00748086`. It saves the original registration, disables loading the extension, and restarts WLAN AutoConfig. Wi-Fi may briefly disconnect. Intel-specific features may depend on the extension, and a driver update may register it again.

## Task Manager capture

Windows Task Manager shows the Windows Wireless LAN 802.11 Extensibility Framework process using 756.4 MB of memory.

![Task Manager showing the wireless LAN extensibility process using 756.4 MB of memory](images/wlanext-task-manager.jpg)

## Apply after reinstalling Windows

1. Install the Wi-Fi driver.
2. Download `Fix-WlanExt.ps1` and `Fix-WlanExt.bat` into the same folder.
3. Double-click `Fix-WlanExt.bat`. It requests administrator rights, then runs the script.

To preview the change first, or to restore the original registration, run the batch file from a terminal with the same switches the script accepts:

```bat
Fix-WlanExt.bat -WhatIf
Fix-WlanExt.bat -Restore
```

Or run the PowerShell script directly. Open Windows PowerShell as administrator in the folder containing the script, run the first command to preview the change, and if it identifies the expected adapter, run the second command to apply it.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1 -WhatIf
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Fix-WlanExt.ps1
```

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
