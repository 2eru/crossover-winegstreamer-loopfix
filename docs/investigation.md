# How the cause was found

Setup: MacBook Air 15" (M2, 2023, 8 GB), macOS 27.0, CrossOver 26.3 trial (Rosetta build), Windows Steam in a bottle. The game is Unreal Engine 5 and plays its videos through Electra, which uses Media Foundation's H.264 and AAC decoders. In Wine those live in `winegstreamer`.

Everything here comes from CrossOver logs with the `+mfplat` channel (it also turns on Wine's GStreamer debug output) and from a few diagnostic builds of the DLL. I removed my user paths from the quotes.

## Starting point

With no patch, Femme Soule doesn't show up and the game softlocks after the first drink. With MacGameFix's 3-byte "Unreal Engine videos" patch applied by hand, videos play, but every looping animation stops after its first loop.

I disassembled the original DLL and matched it against CrossOver's source to see what those 3 bytes do. The `75 → eb` after `strcmp(sysname, "Darwin")` is in `transform_GetOutputAvailableType` and disables CrossOver hack 26265, which hides NV12 on macOS. The two `01 → 00` are arguments to `IMFAttributes::SetUINT32` (vtable +0xa8) and set `MF_SA_D3D_AWARE` and `MF_SA_D3D11_AWARE` to FALSE.

## What the game does at a loop

At the end of every loop Electra sends both decoders END_OF_STREAM, DRAIN, FLUSH and START_OF_STREAM, in that order. Nothing was refused (`MF_E_NOTACCEPTING` never shows up), so the game side is fine.

GStreamer picks `vtdec_hw` (VideoToolbox) for H.264. When a loop works, the log shows `First buffer since flush`; when it fails, that line never comes. One decoder got a loop at 1:50 and produced nothing for the next 30 seconds. The same decoder also prints this 198 times:

```
FIXME videodecoder gst_video_decoder_drain_out:<vtdechw0> Sub-class should implement drain()
```

## What I tried

1. Maybe vtdec just can't resume after drain and flush, so take it out of the picture with `GST_PLUGIN_FEATURE_RANK=vtdec_hw:NONE,vtdec:NONE`. The videos disappeared completely. CrossOver has no software H.264 decoder, so vtdec has to stay.

2. Work around it by creating a new GStreamer transform on FLUSH (`try_create_wg_transform`). New decoders were created, but every one failed straight away with `Error decoding frame -12909` (`kVTVideoDecoderBadDataErr`).

3. Maybe the game sends SPS/PPS only once and the new decoder never gets them. I made a build that re-inserts the sequence header and another that logs the first bytes of every sample. This was wrong: the first sample after a loop is byte-for-byte the same as the first play's, SPS/PPS included. The only difference is the discontinuity flag.

   ```
   LOOPFIX gen 1 input: time 0 clean 1 disc 0 len 33383 data 00 00 00 01 67 4d 40 32 95 90 02 80 0b 5b 01 10 00 00 3e 80 00 0b b8 08 40 00 00 00 01 68 eb 8f 20 …
   LOOPFIX gen 2 input: time 0 clean 1 disc 1 len 33383 data 00 00 00 01 67 4d 40 32 95 90 02 80 0b 5b 01 10 00 00 3e 80 00 0b b8 08 40 00 00 00 01 68 eb 8f 20 …
   ```

4. The flag changes how `h264parse` handles timestamps (first-play frames reach vtdec without a PTS, the failing ones with one). Removing it from the first sample after recreation took decode errors down to zero. Loops now decoded, but the player still stopped on the third play.

5. Maybe vtdec's 7-frame reorder latency starves the player at the loop. I rewrote the SPS so vtdec keeps 2 to 4 frames and checked the result with GStreamer's own H.264 parser. The latency went down and nothing else changed, so I took it out again.

6. Then I looked at audio. Wine's AAC decoder ignores DRAIN and FLUSH (it just prints `stub!`, upstream too). Comparing audio timestamps across loops, one decoded frame from one loop comes out after the next loop starts, at 1.024 s on a 1.0027 s clip. In two separate logs, the loop right after that was exactly the one the player gave up on.

7. Creating a new AAC transform on FLUSH (and removing the flag there as well) fixed it. The loops kept going for as long as I tested (30 s and more), on the title screen and in-game.

The AUD units in the stream (`09 10`, `09 30`) say it only has I and P frames.

## Things that turned out unrelated

The background music option playing the default track happens with the completely unpatched DLL too, so it isn't caused by this. Only H.264 and AAC go through `winegstreamer` in this game, so the music probably goes through Unreal's own audio.

I also tried making the AAC decoder hand out its held frame on DRAIN, like Windows does. It wasn't needed and made the patch drift further from upstream, so I removed it.

## Known limitation

Recreating the decoder on every loop means a new VideoToolbox session (about 170 ms) plus its initial latency, which sometimes shows up as a hitch of about 0.1 s. The real fix would be making vtdec resume after drain and flush, but that's inside the GStreamer plugin, a macOS binary, not in `winegstreamer.dll`.

## Upstream

`aac_decoder.c` in Wine master still answers every `ProcessMessage` with a `stub!` FIXME, so the leftover frame isn't specific to CrossOver.
