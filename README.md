# baba

CLI tool that lists connected block devices and shows their S.M.A.R.T. health at a glance. Packages also ship `secureerase` for ATA security erase via `hdparm`.

Requires root. Depends on `python3`, `smartmontools`, and `hdparm`.

Supported device prefixes: `sd`, `nvme`, `vd`, `mmcblk`, `sr`.

## Install

### APT (Debian / Ubuntu)

One-time bootstrap from a [release](https://git.gecloud.pl/schluggi/baba/releases) `.deb` (also installs the Gitea APT source + key):

```bash
sudo apt install ./baba-v<version>.deb
sudo apt update
```

Afterwards updates work via the registry:

```bash
sudo apt install --only-upgrade baba
```

Or configure the source manually without a local `.deb`:

```bash
sudo mkdir -p /etc/apt/keyrings
sudo curl -fsSL \
  https://git.gecloud.pl/api/packages/schluggi/debian/repository.key \
  -o /usr/share/keyrings/schluggi-archive-keyring.asc
echo "Types: deb
URIs: https://git.gecloud.pl/api/packages/schluggi/debian
Suites: stable
Components: main
Architectures: all
Signed-By: /usr/share/keyrings/schluggi-archive-keyring.asc" \
  | sudo tee /etc/apt/sources.list.d/schluggi.sources
sudo apt update
sudo apt install baba
```

### RPM (Fedora / RHEL / openSUSE)

One-time bootstrap from a [release](https://git.gecloud.pl/schluggi/baba/releases) `.rpm` (also installs the Gitea yum/dnf repo):

```bash
sudo rpm -Uvh baba-v<version>.rpm
# or: sudo dnf install ./baba-v<version>.rpm
```

Afterwards updates work via the registry:

```bash
sudo dnf upgrade baba
```

Or configure the repo manually:

```bash
sudo dnf config-manager --add-repo \
  https://git.gecloud.pl/api/packages/schluggi/rpm.repo
sudo dnf install baba
```

Older builds are also available at [files.das-it-gesicht.de](https://files.das-it-gesicht.de/Projekte/Baba/).

## Usage

### List all drives

```bash
sudo baba
```

Example output columns: Device, Vendor / Model, Serial, Firmware, Size, Runtime, Written, Rpm, Life, S.M.A.R.T.

### Single device

```bash
sudo baba /dev/sda
sudo baba nvme0n1
```

### Binary size units (KiB / MiB / GiB …)

```bash
sudo baba -m
sudo baba --mib /dev/nvme0n1
```

### Verbose (no truncated fields)

```bash
sudo baba -v
```

### Timeout for smartctl

Default is 4 seconds. Increase for slow or busy drives:

```bash
sudo baba -t 10
sudo baba --timeout 15 /dev/sdb
```

### Written column

NVMe uses Data Units Written (× 512 000 bytes). For SATA, the unit is taken from the SMART attribute name when the drive database renames it (e.g. GiB / 32 MiB), otherwise from the logical sector size (default 512 bytes). Keep the drive database current with `-u` for best results.

### Update smartmontools drive database

Package install/upgrade already runs `update-smart-drivedb`. Manually:

```bash
# Signed release-branch DB (recommended; wraps update-smart-drivedb)
sudo baba -u
sudo baba --update-drivedb

# Unsigned trunk/master DB when you need newer drive definitions
sudo baba -U
sudo baba --update-drivedb-trunk
```

### Help

```bash
sudo baba -h
```

## secureerase

ATA Security Erase helper. Pass the target device path:

```bash
sudo secureerase /dev/sdX
```

This sets a temporary security password and runs `hdparm --security-erase-enhanced` when the drive supports it, otherwise `--security-erase`. If neither is supported, the script exits with an error. **All data on the drive will be destroyed.** Only use on drives you intend to wipe.

## From source

```bash
sudo PYTHONPATH=src python3 src/baba.py
sudo PYTHONPATH=src python3 src/baba.py /dev/sda -v
```

