# crossover-winegstreamer-loopfix

A patched `winegstreamer.dll` for CrossOver 26.3 on macOS that fixes looping in-game videos freezing after the first loop.

I made this for PUKEY GODDESS SHOT TRICK (Steam 4150720). It's an Unreal Engine 5 game that plays its character animations as looping H.264 videos, and on CrossOver Femme Soule's idle animation would play once and then freeze. The DLL also includes the fix for videos not showing up at all, so this one file is enough to play the game.

Korean version: [README.ko.md](README.ko.md). How I tracked the cause down: [docs/investigation.md](docs/investigation.md).

Not affiliated with CodeWeavers, the game's developer or MacGameFix. Use at your own risk.

## What it fixes

- Videos not showing, Femme Soule invisible, softlock after the first drink
- Looping animations stopping after one loop (title warning screen, Femme in-game)

Not fixed: a short hitch (about 0.1 s) at some loop points. The background music option playing the default track is unrelated; it happens on unpatched CrossOver too.

## Requirements

You need CrossOver 26.3 (the installer refuses other versions) and the game installed with Windows Steam inside a CrossOver bottle. It works on the trial too and doesn't touch licensing.

Tested on a MacBook Air 15" (M2, 2023, 8 GB) with macOS 27.0 and CrossOver 26.3 trial, Rosetta build. I haven't tried other setups.

macOS 27 says support for Intel-based apps ends in macOS 28. This DLL runs under Rosetta like the rest of CrossOver's default build, so it will be affected the same way.

## Install

1. Download this repo (Code → Download ZIP) and unzip it, or `git clone` it.
2. Quit CrossOver, including Steam and the game inside it.
3. In Terminal, go to the folder and run the installer:

   ```
   cd ~/Downloads/crossover-winegstreamer-loopfix-main
   bash scripts/install.sh
   ```

4. `Done.` on the last line means it's installed.

It backs up your current `winegstreamer.dll`, checks the checksum, copies the patched one into CrossOver.app and re-signs the app. If it stops with an `Error:` line, the message says what's wrong (usually CrossOver still running, or a version other than 26.3).

To undo it, run `bash scripts/install.sh --uninstall`, or just reinstall CrossOver.

Updating CrossOver replaces the file, so you'll need to run the installer again afterwards (only if it's still 26.3).

## What changes

Only one file: `CrossOver.app/Contents/SharedSupport/CrossOver/lib/wine/x86_64-windows/winegstreamer.dll`. It's rebuilt from CrossOver 26.3's own Wine source with [this patch](patches/0001-winegstreamer-fix-looping-video-on-macOS.patch). Since it lives inside the app, it applies to every bottle in that CrossOver.

Taken from MacGameFix's "Unreal Engine videos" fix and redone in source: the H.264 decoder offers NV12 on macOS again, and reports that it is not D3D-aware.

Found and fixed here: on every loop (FLUSH) both the H.264 and the AAC decoder now start over with a fresh GStreamer transform, and the discontinuity flag is removed from the first sample after that.

## Why it froze

After a loop, macOS's VideoToolbox decoder never gave out another frame. Making a new decoder at each loop helped, but the new one failed with error -12909 because the first sample after a loop carries a discontinuity flag. The data was otherwise identical to the first play, which has no flag.

Even then playback stopped on the third play. Wine's AAC decoder ignores flush (upstream Wine too), so one audio frame from the previous loop leaked into the next one, at 1.024 s on a 1.0027 s clip. The loop after that was always the one the game gave up on.

## Building it yourself

`scripts/build.sh` rebuilds the DLL from the CrossOver 26.3 source in about a minute. The code comes out identical to the release; only the PE timestamp and checksum differ. Details in [docs/building.md](docs/building.md).

## Credits

[MacGameFix](https://github.com/MathiasKowoll/MacGameFix), where the NV12 and D3D changes come from. [pukey-crossover-video-fix](https://github.com/Litehubs/pukey-crossover-video-fix), a different fix that doesn't modify CrossOver.app and also works around a D3DMetal freeze this one doesn't cover.

I worked this out together with Claude (Anthropic). I did the testing on my Mac, collected the logs and made the calls.

## License

LGPL 2.1 or later, like Wine ([LICENSE](LICENSE)). CrossOver is a trademark of CodeWeavers, Inc.
