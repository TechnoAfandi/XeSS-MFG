XeSS MFG pack for PC ports and games  -  By Techno Afandi
https://technoafandi.com/
========================================================

Intel XeSS Frame Generation up to 4x on NVIDIA RTX GPUs, through a modded OptiScaler that
turns the game's own DLSS / FSR frame gen into XeSS FG with its own frame pacing for 3x / 4x.

What you need
  - A folder path without Arabic or other letters your Windows language cannot convert.
    OptiScaler itself cannot start from such a folder. If you move the game folder, install again.
  - A 64-bit game or port that runs in DirectX 12. Vulkan-only games will not work.
  - Best with games that have DLSS Frame Generation (Streamline 2.x) or FSR 3 frame gen.
    With only an upscaler (DLSS / XeSS / FSR2) it is experimental.
  - Do not use it in online games with anti-cheat, you can get banned.

Three versions, same result
  XeSS MFG by Techno Afandi.exe
                        the app. It can be shared alone and unpacks itself at every start,
                        which takes a few seconds.
  XeSS MFG Window.bat   a small window with buttons. Needs the "files" folder next to it.
  Install.bat           the text version, also for the command line. Always installs 4x.
                        Needs the "files" folder next to it.
  You can install with one and uninstall with another.

Pack files (first install only)
  The DLLs (OptiScaler, XeSS FG, XeLL, D3D12 Agility, FSR 4.1, DLSS) are not inside the app or the
  scripts. The first install downloads them once (about 140 MB, 8 connections at once, with a
  progress bar) from go.technoafandi.com, checks
  each one against a fixed SHA-256 and keeps them in %LOCALAPPDATA%\XeSS-MFG\files. A file that does
  not match is refused. Offline? Put the DLLs next to installer.ps1 in "files" and they are used.

Install with the app
  1. Close the game and its launcher.
  2. Game: drop the MAIN game folder on the window and check that the right exe is marked.
  3. Settings: pick 2x, 3x or 4x and the upscaler.
  4. Install: press Install, then follow the steps it shows for the game.
  The app is not signed, so Windows SmartScreen may warn about an unknown publisher.
  If it does not open: it shows a message with the reason. Check the protection history of your
  antivirus and keep 1 GB free on the Windows drive. The log is XeSS-MFG-log.txt, type %TEMP% in
  the Explorer address bar to find it. Install.bat does the same job without the app.

Install with the text version
  1. Close the game and its launcher.
  2. Run Install.bat and drag the MAIN game folder onto it (or the game exe itself).
  3. The installer finds the game and shows its name, version, exe and graphics API.
     Answer Y if it is right, L to see every exe, F to choose another folder.
  4. Choose [1] Install.

Upscaler: DLSS, FSR 4.1 or XeSS
  XeSS makes the extra frames. The upscaler is a separate choice, and DLSS is the default on RTX
  cards. Change it before installing, or in game with the Insert menu.
  - DLSS     needs an RTX card. The game's own nvngx_dlss.dll is used if it has one. If not, the
             pack adds DLSS 310.9.16. This is only the upscaler, not DLSS frame generation.
  - FSR 4.1  modded 4.1.1b (INT8) that also runs on NVIDIA and Intel, not only AMD. Always
             installed, in OptiScaler_FSR4\. In the Insert menu pick FSR 3.X, version 4.1.1b.
  - XeSS     only if the game ships libxess.dll.
  Cannot change the upscaler in the Insert menu? Turn off Ray Reconstruction in the game or its
  launcher and restart. It only exists in DLSS, so OptiScaler hides the upscaler list while it is on.
  "Presets are overridden externally" is only about the DLSS preset set in the NVIDIA App.

Games with several exes
  Launchers, crash reporters, setup files and backup copies are recognised. OptiScaler goes next
  to the real game exe, for example bin\win64\, even if the launcher is in the main folder.
  If two exes could both be the game (Game.exe and Game_plus.exe), you choose. If the Insert menu
  does not open in game, run Install.bat again and pick the other exe.

What it checks
  - XeSS files: if the game has none, the pack brings them. The same version is left alone.
    A different libxess_fg.dll / libxell.dll next to the exe is backed up and replaced.
  - Frame gen: picks the right OptiScaler input (dlssg, fsrfg, fsrfg30, upscaler).
    Wrong guess? Use [3] in the menu to change it.
  - Other mods: an old OptiScaler, fakenvapi or nvngx.dll is moved to _xess_mfg_backup\.
    If dxgi.dll belongs to another mod such as ReShade, OptiScaler can use another name beside it.

In the game
  Turn on DLSS and frame generation, 2x or higher. The installer shows the exact steps.
  Do not turn on the game's own XeSS frame gen, frames would be generated twice.
  Insert opens the OptiScaler menu. XeFG interpolation count: 1 = 2x, 2 = 3x, 3 = 4x
  (also OptiScaler.ini [XeFG] InterpolationCount).

vodka launcher settings
  Upscaler = DLSS, Frame generator = Streamline, Frame generation = 2x or higher,
  then restart the game. Do not pick XeSS as the frame generator.

Uninstall
  In the app: choose the same game, open Install, press Uninstall.
  With Install.bat: choose the same game, then [2]. Both can put your backed-up files back.
  Files that a game update replaced are left alone.

Command line, no questions asked:
  Install.bat "<game folder or exe>" install     (or uninstall)
  Exit code 0 = done, 1 = nothing installed. If several exes could be the game, pass the exe path.
