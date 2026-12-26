# janeway-dictate

The offline speech engine of Jane's dictation: `io.janeway.jaynux.Dictate1.Transcribe(path, language)` turns an
audio file into text with [faster-whisper](https://github.com/SYSTRAN/faster-whisper), on this computer, without a
server. It has no recording, no window and no shortcut of its own.

Everything the person sees comes from **Jane on Linux** (package `janeway-device`, module „Diktat“):

| What | Where |
|---|---|
| Recording, shortcut `Super+D`, the service | `jane-dictation` in janeway-device |
| Pill, level meter, sounds, panel icon, clipboard | GNOME extension `jane@janeway.io` (module Diktat) |
| Options (design, sounds, position, language, model) | GSettings `io.janeway.device.diktat`, set in jane-ui or Jaynux Settings |
| Speech recognition | this repo |

The engine starts on demand through D-Bus activation and stays out of memory otherwise.

## Install

As a package (recommended): Jane on Linux recommends `janeway-dictate`; the download page
`https://janewaylabs.com/jane-on-linux/` carries it for Arch, Debian/Ubuntu and Fedora. On Jaynux it is
preinstalled (`jaynux-dictate`).

From the source into your home: `./install.sh` (venv, D-Bus activation, optional model download).

Packages: `packaging/pakete-bauen.sh arch|deb|rpm <folder>` builds them in a throwaway container of the target
distribution; the file list lives in `packaging/ablegen.sh` (also used by `jaynux-dictate` in
janeway-linux-packages).

## D-Bus

- `io.janeway.jaynux.Dictate1` at `/io/janeway/jaynux/Dictate1`: `Transcribe(s path, s language) → (s text, d seconds)`,
  signals `ModelProgress(s, d)`, `Failed(s code, s message)`, `Done(s, s)`. An empty `language` uses the setting.
- `de.jt.Dictate` stays an alias for `Toggle/Start/Stop/Status` until 2027-11-29 (one year from 0.3.1); it forwards
  to `jane diktat`.

## CLI

```
jt-dictate --check     # is everything in place
jt-dictate --download  # load the model ahead of time
jt-dictate --engine    # run the engine by hand
jt-dictate --version
```

## Whisper Models

| Model | Size | Speed | Accuracy |
|-------|------|-------|----------|
| `tiny` | ~75 MB | Very fast | Good |
| `base` (default) | ~150 MB | Fast | Very good |
| `small` | ~500 MB | Medium | Excellent |
| `medium` | ~1.5 GB | Slow | Outstanding |
| `large-v3` | ~3 GB | Very slow on CPU | Best |
| `turbo` | ~1.6 GB | Medium (close to `large-v3` quality) | Excellent |

Pick one in Jane (page Diktat → Sprachmodell; on Jaynux also in Jaynux Settings). The model is
downloaded on first use; run `jt-dictate --download` beforehand (the installer offers it) so the
first dictation works instantly and offline. Models are cached by Hugging Face under
`~/.cache/huggingface/hub`.

## Advanced configuration

`~/.config/jt-dictate/settings.json` for the expert settings. `model` and `language` come from Jane
(GSettings `io.janeway.device.diktat`, keys `modell` and `sprache`) whenever Jane on Linux is installed; the
file only counts without Jane.
The engine re-reads it before every recognition, no restart needed. Invalid values fall back to the
default and are logged.

| Key | Default | Meaning |
|-----|---------|---------|
| `model` | `"base"` | `tiny`, `base`, `small`, `medium`, `large-v3`, `turbo`, a local model directory or a Hugging Face repo `org/name` |
| `language` | `null` | `null`/`"auto"` detects the language, else a code such as `"de"`, `"en"` (faster and more accurate when you always speak one language) |
| `device` | `"cpu"` | `cpu`, `cuda` or `auto`. If the GPU libraries are missing the engine falls back to the CPU once and logs it |
| `compute_type` | `"int8"` | `int8`, `int8_float16`, `float16`, `float32`, ... (`float16` for GPUs) |
| `cpu_threads` | `0` | `0` = automatic |
| `beam_size` | `5` | 1 (fastest) to 10 |
| `vad_filter` | `true` | Skip silence before recognition |

### Logs and diagnostics

- Log file: `~/.local/state/jt-dictate/engine.log` (rotating, never contains dictated text).
  `JT_DICTATE_DEBUG=1 jt-dictate --engine` logs more.
- Errors reach you in clear words (Jane's panel menu and a GNOME message) and on
  D-Bus: the signal `Failed(code, message)` and the error name `io.janeway.jaynux.Dictate1.Error.<code>`.
  Codes: `ModelUnavailable`, `InvalidModel`, `InvalidLanguage`, `OutOfMemory`, `DeviceUnavailable`,
  `AudioUnreadable`, `EngineBroken`, `InvalidPath`, `Failed`.
- Watch the bus: `busctl --user monitor io.janeway.jaynux.Dictate1`.

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| Nothing happens on the key / icon click | `jt-dictate --check`; Jane must be installed (`jane diktat toggle` works in a terminal) |
| "Sprachmodell fehlt" | No internet on first use: run `jt-dictate --download` while online |
| "Zu wenig Speicher" | Choose a smaller model |
| "Grafikkarte lässt sich nicht nutzen" | Set `"device": "cpu"` or install the CUDA libraries |
