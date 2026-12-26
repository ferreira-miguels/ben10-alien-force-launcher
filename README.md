## Ben 10: Alien Force (PS2) on PC, v0.1.0 (experimental)

A launcher that builds the game **on your computer**, from **your own disc**, using static recompilation.

> First release. RecompLauncher integration has not been tested yet.

### Features
- Builds from an ISO that you choose
- Optional HD textures (community pack, still in development)
- PlayStation or Xbox button icons
- Internal resolution from 1x to 4x

### Requirements
- Windows 10 or later
- ISO of the US version of the game (**SLUS-21815**)
- Internet connection for the first setup (the build tools are about 312 MB)
- Optional: [HD textures v0.3](https://github.com/Atreus171/Ben10-Alien-Force-PS2-HD-Textures/releases/tag/v0.3) (about 1.1 GB)

### Running it without RecompLauncher
Extract the zip into a folder with a short path, open a terminal there and run:

    .\Ben10.bat prepare "game=C:\$path$\game.iso" "textures=C:\$path$\textures.zip"
    .\Ben10.bat play

You can change some settings at startup, such as switching between HD textures and controller icons (if you downloaded the HD textures), as well as the 3D scale (which does not affect textures, only the rendered models). Command with the available parameters (keep only the option you choose for each):

    .\Ben10.bat play tex=hd|original buttons=xbox|playstation scale=1..4

### Known issues
- The European version is not supported;
- The HD textures cover only part of the game, as they are still a work in progress by Atreus171.

Found a bug? Open an issue and attach `recompdata\build.log`.

### Credits
- [ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp) (GPL-3.0), based on Samir Nuri's ps2-web-recomp, with graphics code from PCSX2
- HD textures and Xbox icons: [Atreus171](https://github.com/Atreus171/Ben10-Alien-Force-PS2-HD-Textures)

### Legal notice
Non-profit fan project, not affiliated with the trademark owners. **No game files are distributed.** Do not share your ISO or the compiled files.
