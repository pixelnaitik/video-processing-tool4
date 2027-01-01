> **Video Processing Tool**
> A C based video application with playback, conversion, repair and editing features. See the build instructions and project architecture below.

<div align="center">
  <img src="doc/logo.png" alt="Video Processing Tool Logo" width="128" height="128" />
  <h1>Video Processing Tool</h1>
  <p><strong>A lightweight, open-source desktop video processing app written in C with Dear ImGui, GLFW, miniaudio, and FFmpeg.</strong></p>
  <p>
    <img alt="Language" src="https://img.shields.io/badge/language-C11%20%2F%20C%2B%2B17-blue" />
    <img alt="License" src="https://img.shields.io/badge/license-GPL--3.0-green" />
    <img alt="Build" src="https://img.shields.io/badge/build-CMake%20%2B%20Ninja-informational" />
  </p>
</div>

---

## Overview

**Video Processing Tool** is designed to be a fast, low-memory desktop video editor and utility with no heavyweight GUI framework overhead. It links FFmpeg libraries directly (`libavformat`, `libavcodec`, `libavfilter`, `libswscale`, `libswresample`) for real-time preview and safe, atomic video exports.

## Features

The application has five tabs:

- **Editor** — Drag-and-drop or browse to load a video, live `ffplay`-style preview with A/V sync (`vp_engine.c` + `miniaudio`), interactive crop overlay, rotation (`90°`, `180°`, `270°`, custom), horizontal/vertical flip, aspect-ratio controls, volume (`+25%`/`+50%`/`-25%`/`-50%`), mute, stereo-to-mono, cover thumbnail add/remove/capture-from-frame, soft subtitle add/remove, trim timeline with async filmstrip decoding (`thumb_strip.c`), audio track waveform timeline (`audio_wave.c`), live output filename preview, overwrite auto-numbering, atomic `.part` writes, elapsed time & ETA, and cancel/retry support.
- **Convert** — Transcode container format (`mp4`, `mkv`, `mov`, `webm`, `avi`), video codec (`libx264`, `libx265`, `libvpx-vp9`, `h264_nvenc`, `h264_qsv`, `h264_amf` with automatic CPU fallback), quality presets (`Fast`, `Medium`, `High Quality`), CRF vs. target bitrate control, and audio codec/bitrate (`aac`, `libmp3lame`, `libopus`).
- **Repair** — Inspect container/stream metadata via FFmpeg `avformat` diagnostics (broken metadata, damaged indexes, missing `moov` atoms) and attempt a lossless recovery remux (`-err_detect ignore_err -fflags +genpts+igndts -c copy -movflags +faststart`).
- **Settings** — Dark / Light theme toggle (synced with Windows titlebar), default Quick Save & output folder, preferred hardware encoder, log level (`DEBUG`/`INFO`/`WARN`/`ERROR`), Open Log File, and Reset Defaults (persisted in `vpt_prefs.ini`).
- **Info** — App version, live runtime versions (FFmpeg, GLFW, Dear ImGui), detected encoders list, keyboard shortcut table, and GPL-3.0 third-party notices.

---

## Screenshots & Architecture

### High-Level Design

![High-Level Design](doc/High_Level_Design.png)

### Application Screenshots

#### Editor (earlier UI)

![Earlier editor view](doc/screenshots/single_click.png)

![Earlier editor view in fullscreen](doc/screenshots/single_click_fullscreen.png)

> These screenshots show an earlier UI; the editor tab and empty state have since changed.

---

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Space` | Play / Pause preview |
| `M` | Mute / Unmute audio |
| `←` / `→` | Step one frame back / forward |
| `I` / `O` | Set Trim Start / End at playhead |
| `Ctrl + O` | Open video file |
| `Ctrl + Enter` | Export processed video |
| `Ctrl + Z` / `Ctrl + Y` | Undo / Redo edit |
| `Esc` | Exit crop overlay |

---

## Prerequisites

- **Compiler**: GCC / MinGW-w64 (UCRT POSIX recommended on Windows) or Clang
- **Build tools**: CMake ≥ 3.16 and Ninja (or Make)
- **Bundled dependencies** (under `deps/` and `src/vendor/`):
  - `deps/ffmpeg/` — FFmpeg Win64 GPL shared dev build (`include/`, `lib/`, `bin/*.dll`)
  - `deps/glfw/` — GLFW 3.4 precompiled binaries
  - `src/vendor/cimgui/` — Dear ImGui + cimgui
  - `src/vendor/stb_image.h`, `src/vendor/tinyfiledialogs.c`, `src/vendor/cJSON.c`, `src/vendor/subprocess.h`, `src/miniaudio.h`

---

## Building from Source

```powershell
cmake -S . -B build -G Ninja -DCMAKE_C_COMPILER=gcc -DCMAKE_CXX_COMPILER=g++ -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

On Windows, CMake automatically copies all required FFmpeg runtime DLLs, `LICENSE`, and `THIRD_PARTY_NOTICES.md` into `build/` next to `video-processing-tool.exe`.

### Running Tests

```powershell
ctest --test-dir build --output-on-failure
```

This runs `test_ve`, the pure-C unit test suite covering `ve_dsl.c`, `ve_ops.c`, and `ve_plan.c` (no FFmpeg or GPU required). The suite does not currently test playback, export, or the UI.

### Running the App

Launch `build\video-processing-tool.exe` on a machine with OpenGL 2.1+ (3.2 Core preferred).

---

## Project Structure

```text
video-processing-tool-dev/
├── CMakeLists.txt
├── LICENSE                     # GPL-3.0
├── THIRD_PARTY_NOTICES.md
├── .github/workflows/ci.yml    # Automated unit-test CI
├── asset/                      # SVG icons & icomoon.ttf
├── deps/                       # Local FFmpeg & GLFW dev packages
├── doc/
│   ├── logo.png / logo.svg
│   ├── High_Level_Design.png
│   ├── project_requirenment.md
│   ├── tool_stack.md
│   └── screenshots/
├── src/
│   ├── main.c                  # Entry point, UI layout, shortcuts, undo/redo
│   ├── ui/ui_theme.h              # Dark / Light theme tokens & DWM sync
│   ├── ui/ui_prefs.h              # Persistent vpt_prefs.ini settings
│   ├── ui/ui_tabs.h               # Convert, Repair, Settings & Info tabs
│   ├── vp_engine.c / .h        # Multi-threaded playback & A/V sync engine
│   ├── ve_export.c             # Direct VePlan builder, atomic writes, ETA, repair
│   ├── ve/                     # Pure-C edit DSL/planner + libav executor
│   ├── thumb_strip.c           # Async filmstrip thumbnail decoder
│   ├── audio_wave.c            # Async PCM waveform peak extractor
│   ├── vp_thumb.c              # Cover frame BMP exporter
│   ├── test.c                  # Interactive crop overlay widget
│   ├── os.c                    # Cross-platform path, disk & shell helpers
│   ├── logger.h / config.h / util.c
│   ├── icon_moon.h / icon_font.h
│   ├── app.rc                  # Windows version metadata resource
│   └── vendor/
└── tests/
    └── test_ve.c               # Pure-C unit tests for ve module
```

---

## License

This project is open source under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). This aligns with the bundled GPL FFmpeg build (including `libx264` and `libx265`).
