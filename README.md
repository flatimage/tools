# FlatImage Tools

Static tool binaries embedded into [FlatImage](https://github.com/flatimage/flatimage).

## Subprojects

| Tool | Description | Source | License |
|------|-------------|--------|---------|
| [bash](https://ftpmirror.gnu.org/gnu/bash/) | Shell (patched: `BASHRC_FILE` env) | GNU tarball | GPL-3.0 |
| [busybox](https://busybox.net/) | Compact Unix utilities | git submodule | GPLv2 |
| [bubblewrap](https://github.com/containers/bubblewrap) | Unprivileged sandboxing (patched: `--error-fd`, EBUSY retry) | git submodule | LGPLv2+ |
| [ciopfs](https://github.com/martanne/ciopfs) | Case-insensitive FUSE overlay | git submodule | GPLv2 |
| [DwarFS](https://github.com/mhx/dwarfs) | Compressed read-only filesystem | pre-built binary | MIT / GPL-3.0 |
| [flatcapsule](https://github.com/flatimage/flatcapsule) | Host GPU-driver capture (capsule manifest) | pre-built binary | Apache-2.0 |
| [flatroot](https://github.com/flatimage/flatroot) | Generic rootfs bootstrapper | pre-built binary | MIT |
| [ImageMagick](https://github.com/ImageMagick/ImageMagick) | Image processing (icon conversion) | git submodule | ImageMagick |
| [fuse-overlayfs](https://github.com/containers/fuse-overlayfs) | User-space overlay filesystem | git submodule | GPL-2.0 |
| [unionfs-fuse](https://github.com/rpodgorny/unionfs-fuse) | User-space union filesystem (patched: static linking) | git submodule | BSD-3-Clause |

## Architectures

All tools are built for five architectures:

- `x86_64`
- `aarch64`
- `armv7l`
- `i686`
- `riscv64`

## Building

Each tool has a Dockerfile in `docker/` and is built via:

```bash
./scripts/release.sh <tool> <arch>
```

This builds the tool inside Docker (using QEMU for cross-compilation), extracts the
static binary to `dist/<tool>-linux-<arch>`, and generates `dist/<tool>-metadata.json`
with version, source URL, SHA-256 hash, and license information.

### Dependencies

- Docker (with QEMU user-mode emulation for cross-arch builds)
- [jo](https://github.com/jpmens/jo) (JSON output tool, used by `scripts/metadata.sh`)

## CI / Releases

The GitHub Actions workflow (`.github/workflows/release.yml`) runs on `workflow_dispatch`
and builds a **10 x 5 matrix** (tool x arch = 50 jobs). All artifacts are collected and
published as a GitHub (or Gitea) release tagged `v3-YYYYMMDDHHMM`.

Cross-compilation uses Docker with QEMU user-mode emulation. All compiled tools use
`clang` because GCC segfaults under QEMU on non-x86_64 architectures. The CI retries
up to 5 times on QEMU segfault failures.

## Directory Structure

```
tools/
├── docker/          # Dockerfiles (one per tool)
├── patches/         # Patches applied before compilation (bash, bwrap, unionfs)
├── scripts/
│   ├── release.sh   # Build + package a single tool binary
│   └── metadata.sh  # Generate JSON metadata for a binary
├── upstream/        # Git submodules for compiled tools
└── dist/            # Build output (binaries + metadata JSON)
```
