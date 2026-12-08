# 1. Prerequisites

Complete this page before running anything else. Every later step assumes the
device and host already satisfy it.

## Device

| Item | Required |
| --- | --- |
| Model | Kindle Scribe, 1st generation |
| Firmware | 5.20.0.1 (verified). 5.20.3 is verified for the emulator; native patches target the 5.20.x family |
| ABI | ARMv7 hard-float (`kindlehf`), glibc 2.35 |
| Storage | `/mnt/us` mounted and writable; at least 100 MB free for the SDK + payload |
| Access | Root shell over SSH |

> **Out of scope:** jailbreaking the device and enabling root SSH. This
> workspace starts from a device where both already work. Do that first; no
> script here can bootstrap it.

Do not continue if `bash scripts/device/kindle-ssh.sh 'uname -a'` does not
return an ARMv7 hard-float kernel with a writable `/mnt/us`. That helper reads
the connection from `.env`; create it in
[02-host-setup.md](02-host-setup.md#26-create-and-edit-env).

## Host

Choose one:

- **Windows 10/11 + WSL2 Fedora** (the supported path; all scripts assume it).
- **Linux** with the same packages. The shell scripts work unchanged; the
  PowerShell wrappers are Windows-only.

| Requirement | Version | Notes |
| --- | --- | --- |
| WSL distro | Fedora 44 | Set `WSL_DISTRO` in `.env`; the wrapper default is `FedoraLinux-44` |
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
