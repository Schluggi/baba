# baba

CLI tool that lists connected block devices and shows their S.M.A.R.T. health at a glance. Packages also ship `secureerase` for ATA security erase via `hdparm`.

Requires root. Depends on `python3`, `smartmontools`, and `hdparm`.

Supported device prefixes: `sd`, `nvme`, `vd`, `mmcblk`, `sr`.

## Install

Download the `.deb` or `.rpm` from the [Gitea Releases](https://git.gecloud.pl/schluggi/baba/releases) page.

```bash
# Debian / Ubuntu
sudo apt install ./baba-v<version>.deb

# Fedora / RHEL / openSUSE
sudo rpm -Uvh baba-v<version>.rpm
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

### Written bytes with 32 KB LBAs

For non-NVMe devices, recalculate the “Written” column using 32 KB LBAs instead of 512-byte sectors:

```bash
sudo baba -w
sudo baba --written /dev/sda
```

### Update smartmontools drive database

Improves S.M.A.R.T. compatibility (same idea as `update-smart-drivedb`):

```bash
sudo baba -u
sudo baba --update-drivedb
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

