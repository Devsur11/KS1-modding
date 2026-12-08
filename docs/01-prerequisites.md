# 1. Prerequisites

Complete this page before running anything else. Every later step assumes the
device and host already satisfy it.

## Device

| Item | Required |
| --- | --- |
| Model | Kindle Scribe, 1st generation |
| Firmware | 5.20.3 (only supported version) |
| ABI | ARMv7 hard-float (`kindlehf`), glibc 2.35 |
| Storage | `/mnt/us` mounted and writable; at least 100 MB free for the SDK + payload |
| Access | Root shell over SSH |

> **Out of scope:** jailbreaking the device and enabling root SSH. This
> workspace starts from a device where both already work. Do that first; no
> script here can bootstrap it.

The actual connection is configured later in
[02-host-setup.md](02-host-setup.md); the device check runs at the end of that
page, after the repository and `.env` exist.

## Host

Choose one:

- **Windows 10/11 + WSL2 Fedora** (the supported path; all scripts assume it).
- **Linux** with the same packages. The shell scripts work unchanged; the
  PowerShell wrappers are Windows-only.

| Requirement | Version | Notes |
| --- | --- | --- |
| WSL distro | Fedora (recommended) | Set `WSL_DISTRO` in `.env`; sample `FedoraLinux-44` |
| Disk | ≥ 10 GB free | Submodules ~1 GB, build mirror + toolchain + emulator ~5–7 GB |
| Node.js | 24.x | Required by the kppmods UI build |
| Node.js | 16.20.2 | Only for standalone `react-kindle` apps; Metro 0.66 breaks on newer Node |
| Python | 3.10+ | Build scripts and offline tests |
| CMake | 3.25+ | Cross-build |
| Network | Yes | Submodules, Boost dependencies, Bootlin toolchain, opkg feed |

Check the WSL disk that actually matters:

```sh
df -h /mnt/c      # host drive
df -h ~           # WSL VHD (may show more free space than the host)
```

## Optional components

Only needed for specific extensions; [docs/07-extensions.md](07-extensions.md)
lists which.

| Component | Needed by | Where |
| --- | --- | --- |
| KOReader | `quick-tools` SSH toggle (provides dropbear + keys) | `/mnt/us/koreader` |
| Kindle Package Manager (`kmc`) + `sqlite3` | `kindle-package-manager` | `/var/local/kmc/bin/kpm`, `sqlite3` in `PATH` |
| `hw_fonts.f32bin`, `hw_fonts_print.f32bin` | Scribe Toolkit → AI handwriting | `/mnt/us/` |
| `Alexa_events.svg`, `Alexa_questions.svg`, `Alexa_summarize.svg` | Scribe Toolkit → Alexa assets | `/mnt/us/` |
| Registered, online Amazon account | Home Quick notes server paths, AI search, cloud features | Device settings |

## Accounts and data

- The workspace never stores Amazon credentials, device backups, screenshots
  or firmware images in Git.
- Backups created by the scripts live in `backups/` and stay local.
- Device serial numbers and account identifiers must not be added to notes or
  tests; use redacted examples.

## Success

You know the device is a Scribe 1 on 5.20.3, you have a host with WSL2 Fedora,
and you have at least 10 GB free on the drive that holds the WSL image. Continue
with [02-host-setup.md](02-host-setup.md).
