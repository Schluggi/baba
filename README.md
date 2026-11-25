# baba

List connected drives and monitor S.M.A.R.T. status. Packages also ship `secureerase` for ATA security erase.

## Install

Download the `.deb` or `.rpm` from the [Gitea Releases](https://git.gecloud.pl/schluggi/baba/releases) page.

```bash
# Debian / Ubuntu
sudo apt install ./baba_*_all.deb

# Fedora / RHEL / openSUSE
sudo rpm -Uvh baba-*-1.noarch.rpm
```

Dependencies (`python3`, `smartmontools`, `hdparm`) are pulled in by the package manager.

## Usage

```bash
sudo baba
sudo baba /dev/sda
sudo secureerase /dev/sdX
```

Both tools require root.

## Older releases

If you are looking for older releases, check out [this](https://files.das-it-gesicht.de/Projekte/Baba/) page.
