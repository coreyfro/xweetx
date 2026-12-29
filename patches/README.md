# Patches

Changes we make to other people's software. The build applies them by itself.

| Folder | For | Used in |
|---|---|---|
| `buildroot/` | Buildroot, the build system | every image |
| `linux-xo1/` | Linux on the XO-1, every version | XO-1 |
| `linux-xo1-6/`, `linux-xo1-7/` | Linux on the XO-1, only 6.18 or only 7.x | XO-1 |
| `linux-xo4/` | Linux on the XO-4 | XO-4 |
| `global/` | Sugar, the X driver and libraries | every image |
| `v0.2/` | Sugar and activities, new in v0.2 ([README](v0.2/README.md)) | v0.2 |
| `perf/` | a speed-up that costs the help texts in Python | the fast-start images only |
| `noaudio/`, `diagnostic/` | tools for finding faults: an XO-4 without sound, an X driver that counts | by hand only |
| `ask/` | written, but not accepted yet, or accepted in another form. No build reads it | none |
| [`upstream-drafts/`](upstream-drafts/README.md) | what we want to give back to Linux, Sugar and others | none; the owner sends |

Patches for one package only are beside its recipe, in `package/NAME/`.
