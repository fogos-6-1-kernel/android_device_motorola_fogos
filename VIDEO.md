# Native video on Fogos

Fogos inherits Malmo's Codec2 service, video libraries, codec configuration and
Motorola-signed Venus firmware from `sm6375-common`. The matching native
`msm_video.ko` (from `techpack/video`) and merged base DTB (with `techpack/dt-video`
and the Malmo 7 MiB Venus carveout) are built inline from
`kernel/motorola/sm6375-6.1`.

The signed 2026-12-15 ROM built incrementally in the existing Android `out`.
The 2026-12-16 bugreport confirms AVC decoding and encoding at 720x1600.
Concurrent codec overload and a separate surface-encoder callback crash were
also found; see `device/motorola/sm6375-common/VIDEO.md` for the evidence,
framework follow-up and remaining hardware checks. HEVC, VP9 and protected
playback are not established by this capture.
