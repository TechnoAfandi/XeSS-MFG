<div align="center">

<img src="docs/logo.png" width="112" alt="XeSS MFG logo">

# XeSS MFG

**حتى 4x فريمات في ألعاب وبورتات الكمبيوتر — Up to 4x frames in PC games and ports**

[العربية](#بالعربي) · [English](#english)

[![Release](https://img.shields.io/github/v/release/TechnoAfandi/XeSS-MFG?label=release)](https://github.com/TechnoAfandi/XeSS-MFG/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/TechnoAfandi/XeSS-MFG/total)](https://github.com/TechnoAfandi/XeSS-MFG/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](LICENSE)

<img src="docs/screenshot.png" width="760" alt="XeSS MFG app">

</div>

---

<div dir="rtl">

## بالعربي

أداة بتركّب **Intel XeSS Frame Generation** لحد **4x** على كروت NVIDIA RTX، عن طريق نسخة معدّلة من OptiScaler بتحوّل الـ Frame Gen بتاع اللعبة نفسها (DLSS أو FSR) لـ XeSS FG بتوقيت فريمات خاص بيها لـ 3x و 4x.

### المتطلبات

- لعبة أو بورت 64-bit شغّال على **DirectX 12** (ألعاب Vulkan فقط مش هتشتغل).
- الأفضل لعبة فيها DLSS Frame Generation أو FSR 3 Frame Gen. لو فيها Upscaler بس فالموضوع تجريبي.
- مسار فولدر اللعبة من غير حروف عربي أو حروف ويندوز مش قادر يحوّلها.
- **متستخدمهاش في ألعاب أونلاين فيها Anti-Cheat، ممكن تتبند.**

### التحميل

من [صفحة الإصدارات](https://github.com/TechnoAfandi/XeSS-MFG/releases/latest):

| الملف | إيه هو |
|---|---|
| `XeSS-MFG-<version>.exe` | البرنامج، ملف واحد من غير تثبيت |
| `XeSS-MFG-Scripts-<version>.zip` | نسخة السكربتات: `Install.bat` (نصّي) و `XeSS MFG Window.bat` (نافذة صغيرة) |

**أول تثبيت** بيحمّل ملفات الـ DLL مرة واحدة (حوالي 140 ميجا) من `go.technoafandi.com` على 8 اتصالات مع بعض وبيظهر شريط تحميل، وكل ملف بيتراجع بـ SHA-256 ثابت قبل استخدامه، والملف اللي مش مطابق بيترفض. الملفات بتتحفظ في `%LOCALAPPDATA%\XeSS-MFG\files`.

### طريقة التثبيت

1. اقفل اللعبة واللانشر بتاعها.
2. **Game**: اسحب فولدر اللعبة **الرئيسي** على البرنامج واتأكد إن الـ exe الصح متعلّم.
3. **Settings**: اختار 2x أو 3x أو 4x والـ Upscaler.
4. **Install**: دوس Install واتبع الخطوات اللي بتظهر للعبة.

جوه اللعبة: شغّل DLSS و Frame Generation على 2x أو أكتر. متشغّلش XeSS Frame Gen بتاع اللعبة نفسها. زرار **Insert** بيفتح قائمة OptiScaler.

### الـ Upscaler

- **DLSS** (الافتراضي على RTX): بيستخدم ملف اللعبة لو موجود، ولو مش موجود بيضيف DLSS 310.9.16.
- **FSR 4.1**: نسخة 4.1.1b (INT8) بتشتغل على NVIDIA و Intel كمان. في قائمة Insert اختار FSR 3.X وبعدين 4.1.1b.
- **XeSS**: لو اللعبة فيها `libxess.dll` بس.

### إلغاء التثبيت

اختار نفس اللعبة، افتح Install ودوس **Uninstall**. ملفاتك اللي اتعملها نسخة احتياطية بترجع مكانها.

> البرنامج مش موقّع، فممكن SmartScreen يحذّر من ناشر غير معروف.

</div>

---

## English

A tool that installs **Intel XeSS Frame Generation** up to **4x** on NVIDIA RTX cards, through a modded OptiScaler that turns the game's own DLSS or FSR frame gen into XeSS FG, with its own frame pacing for 3x and 4x.

### Requirements

- A 64-bit game or port that runs in **DirectX 12**. Vulkan-only games will not work.
- Works best with games that have DLSS Frame Generation (Streamline 2.x) or FSR 3 frame gen. With only an upscaler it is experimental.
- A game folder path without letters your Windows language cannot convert (OptiScaler can't start from such a folder).
- **Do not use it in online games with anti-cheat. You can get banned.**

### Download

From the [latest release](https://github.com/TechnoAfandi/XeSS-MFG/releases/latest):

| File | What it is |
|---|---|
| `XeSS-MFG-<version>.exe` | The app, a single file, no setup |
| `XeSS-MFG-Scripts-<version>.zip` | The script version: `Install.bat` (text) and `XeSS MFG Window.bat` (small window) |

**The first install** downloads the DLLs once (about 140 MB) from `go.technoafandi.com`, over 8 connections at once, with a progress bar. Each file is checked against a fixed SHA-256 before use, and a file that does not match is refused. They are kept in `%LOCALAPPDATA%\XeSS-MFG\files`. Offline? Put the DLLs in the `files` folder next to `installer.ps1` and they are used instead.

### Install

1. Close the game and its launcher.
2. **Game**: drop the **main** game folder on the window and check that the right exe is marked.
3. **Settings**: pick 2x, 3x or 4x and the upscaler.
4. **Install**: press Install, then follow the steps it shows for the game.

In the game, turn on DLSS and frame generation at 2x or higher. Don't turn on the game's own XeSS frame gen, or frames are generated twice. **Insert** opens the OptiScaler menu (XeFG interpolation count: 1 = 2x, 2 = 3x, 3 = 4x).

Command line, no questions asked:

```bat
Install.bat "<game folder or exe>" install
Install.bat "<game folder or exe>" uninstall
```

Exit code 0 = done, 1 = nothing installed.

### Upscaler

XeSS makes the extra frames; the upscaler is a separate choice.

- **DLSS** (default on RTX): uses the game's own `nvngx_dlss.dll`, or adds DLSS 310.9.16 if it has none.
- **FSR 4.1**: modded 4.1.1b (INT8) that also runs on NVIDIA and Intel. In the Insert menu pick FSR 3.X, then 4.1.1b.
- **XeSS**: only if the game ships `libxess.dll`.

Can't change the upscaler in the Insert menu? Turn off Ray Reconstruction in the game and restart.

### What it checks

- **Several exes**: launchers, crash reporters and setup files are recognised. OptiScaler goes next to the real game exe, for example `bin\win64\`.
- **Frame gen input**: picks `dlssg`, `fsrfg`, `fsrfg30` or `upscaler`. Use `[3]` in `Install.bat` to change it.
- **Other mods**: an old OptiScaler, fakenvapi or `nvngx.dll` is moved to `_xess_mfg_backup\`. A different `libxess_fg.dll` or `libxell.dll` is backed up before it is replaced.

### Uninstall

Choose the same game, open Install and press **Uninstall** (or `[2]` in `Install.bat`). Backed-up files are put back. Files a game update replaced are left alone.

> The app is not signed, so Windows SmartScreen may warn about an unknown publisher.

### Build

Needs Node.js 22 or newer:

```bat
cd app
npm install
npm run build
```

The exe is written to `app\dist\`. It contains the scripts and `OptiScaler.ini` from `files\`, but no DLLs.

### Credits

- [OptiScaler](https://github.com/optiscaler/OptiScaler) (GPL-3.0); this pack uses a modded build.
- Intel XeSS / XeLL, AMD FidelityFX, NVIDIA DLSS and the Microsoft D3D12 Agility SDK belong to their owners. They are not part of this repository.

---

<div align="center">

Made by **[Techno Afandi](https://technoafandi.com/)** · [All projects](https://github.technoafandi.com/)

</div>
