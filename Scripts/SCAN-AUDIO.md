# Scan processing soundtrack

Source: `DestinyLines/Resources/Video/analyzing_halo.mp4` supplied by the user.
Bundled extract: `DestinyLines/Resources/ScanAudio/palm_scan.m4a`.

Extracted AAC audio directly, with no re-encoding:

```sh
ffmpeg -i DestinyLines/Resources/Video/analyzing_halo.mp4 -map 0:a:0 -vn -c:a copy -movflags +faststart DestinyLines/Resources/ScanAudio/palm_scan.m4a
```

Approximately 10 seconds, stereo, 48 kHz. Decoded PCM SHA-256 of both the source
soundtrack and extracted file matches:
`d1db534f7a2f7a925a010c52c451fccdea496717d3c4339055faed7f66122621`.

`ScanSound` uses AVAudioPlayer on a serial queue, loops while scanner processing is
active, fades in at 65% volume, respects Silent Mode and mixes with other audio.
Scanner stops it when processing finishes/fails, its view disappears, or its scene
becomes inactive. Foreground processing resumes it. The scan screen exposes a mute
button backed by `scanSoundMuted` in UserDefaults. The preference defaults to sound
on. Reading narration remains a separate feature.

The old video and unrelated legacy audio stay excluded from the app. The extracted
M4A is the only additional bundled audio resource. Included in TestFlight build 12 at the user’s explicit request.
