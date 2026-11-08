# xiox renderer: target platforms (draft, 2026-11-08)

The render host runs the page renderer for xiox (WP-15): `xweetx-render` (launcher + config) + nxagent
(nx-libs) + Chromium. This file is the source of truth for supported platforms; the CI build matrix is
generated from it. Requests for new platforms go to the pinned "Platform support" issue.

Install order used by the XO's setup wizard:
**distro package -> Snap (Ubuntu, once published) -> container image -> git fallback with static nxagent**.

## Distribution channels (2026-11-08)

| Channel | Use | Status |
|---|---|---|
| Distro packages (.deb / .rpm / PKGBUILD / .apk) | Primary: lightest; Chromium gets the distro's security updates | planned |
| Snap | Ubuntu (whose Chromium is already a snap); Snap Store builds amd64/arm64/armhf/riscv64/ppc64el. Needs store publishing and a confinement plan (nxagent listening for xoom mode; Chromium drawing into nxagent's display) | later |
| OCI container image (amd64, arm64) | macOS, Windows, NAS, anything with Docker/Podman | planned |
| Static nxagent (musl) per arch: x86_64, aarch64, armhf, riscv64 | Distros without nx-libs, and the git fallback (download instead of compile). Ships with XKB data and fonts | planned |
| Flatpak | **Not used**: built for desktop apps, not an SSH-launched service; bundling Chromium in our own Flatpak is complex; Flathub only covers x86_64/aarch64, already covered by the container | rejected |
| Static Chromium | **Impossible / not attempted**: Chromium is always the distro's or vendor's | n/a |

| Platform | Architectures | Format | Chromium | nxagent | Status |
|---|---|---|---|---|---|
| Debian / Ubuntu / Raspberry Pi OS | amd64, arm64, armhf | .deb (arch-independent + deps) | distro | distro | planned (primary) |
| Fedora / RHEL-likes / openSUSE | x86_64, aarch64 | .rpm | distro | distro | planned |
| Arch Linux | x86_64, aarch64 | PKGBUILD | distro | distro | planned |
| Alpine | x86_64, aarch64 | .apk | distro | our build if missing | planned |
| macOS (Intel, Apple Silicon) | amd64, arm64 | OCI image (Docker Desktop / OrbStack / Colima / Podman) | inside image | inside image | planned (NX needs X11; no native macOS path in v1) |
| Windows | amd64, arm64 | OCI image (WSL2 / Docker) | inside image | inside image | planned |
| NAS / other container hosts | amd64, arm64 | OCI image | inside image | inside image | planned |
| RISC-V | riscv64 | .deb/.rpm if distro Chromium exists, else source | to verify per distro | to verify | investigate |
| POWER | ppc64le | .deb/.rpm if distro Chromium exists | to verify | to verify | investigate |
| 32-bit x86 | i686 | none | not available on most distros | n/a | **unsupported** (no maintained Chromium) |
| Anything else | any | git + `make install` | must be provided | built from source | fallback |

## Rules
* Our own code is architecture-independent (shell/Python 3 + config); only nx-libs is ever compiled by us.
* Chromium is never built by us: always the distro's (or the vendor's) package.
* Every release is signed. Each XO image pins the checksums of the renderer release it was built with.
* The renderer reports a protocol version; mismatches fail with a clear message.
