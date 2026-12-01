## [7.0.3](https://git.gecloud.pl/schluggi/baba/compare/7.0.2...7.0.3) (2026-12-01)

### Bug Fixes

* parse Power On Hours with locale separators ([383dd31](https://git.gecloud.pl/schluggi/baba/commit/383dd31bc7d7cfb2568b6902920d1e1f8c35363d))

## [7.0.2](https://git.gecloud.pl/schluggi/baba/compare/7.0.1...7.0.2) (2026-11-27)

### Bug Fixes

* retry smartctl with -d sat for unknown USB bridges ([5022355](https://git.gecloud.pl/schluggi/baba/commit/50223558ea806f381f0805ab5ad925ca7bddbcf9))

## [7.0.1](https://git.gecloud.pl/schluggi/baba/compare/7.0.0...7.0.1) (2026-11-25)

### Bug Fixes

* return None from lifetime when SMART data is missing ([26b327c](https://git.gecloud.pl/schluggi/baba/commit/26b327cba21ef4ce018241dc68f498c5a85a19f9))

## [7.0.0](https://git.gecloud.pl/schluggi/baba/compare/6.6.0...7.0.0) (2026-11-25)

### ⚠ BREAKING CHANGES

* parse Written with locale separators and infer SATA units

### Features

* wrap -u via update-smart-drivedb and refresh DB on install ([d89c368](https://git.gecloud.pl/schluggi/baba/commit/d89c36820dfa4fd41f5ee31f3203c762d472eb32))

### Bug Fixes

* **packaging:** limit apt source to architecture all ([ad85b28](https://git.gecloud.pl/schluggi/baba/commit/ad85b28f9a5f5b6c07703239d5ade7beced8bafc))
* parse Written with locale separators and infer SATA units ([203c4be](https://git.gecloud.pl/schluggi/baba/commit/203c4be15987a453ba6b8e140fac3e685b41ace7))
* show Wear_Leveling_Count in Life instead of hiding as dash ([16a9517](https://git.gecloud.pl/schluggi/baba/commit/16a9517e1a472a974c3301456cd877c3b4bc28a6))

## [6.6.0](https://git.gecloud.pl/schluggi/baba/compare/6.5.0...6.6.0) (2026-11-25)

### Features

* flag failing drives via SMART 196 and NVMe spare ([845b4ed](https://git.gecloud.pl/schluggi/baba/commit/845b4edcafa905e9bf2a2b96d01227f6dfe4faf3))

### Bug Fixes

* **ci:** authenticate package uploads with REGISTRY_USER/TOKEN ([5f2f510](https://git.gecloud.pl/schluggi/baba/commit/5f2f51018dd50a57d15f7d0275f88df1a8596be3))

## [6.5.0](https://git.gecloud.pl/schluggi/baba/compare/6.4.1...6.5.0) (2026-11-25)

### Features

* detect SATA lifetime from generic wear/life SMART attrs ([f50d1a7](https://git.gecloud.pl/schluggi/baba/commit/f50d1a74a7c5ddd1b1f2c0ec6a2abe959bcc0bdd))
* **packaging:** publish deb/rpm to Gitea registries with repo sources ([6e49c4d](https://git.gecloud.pl/schluggi/baba/commit/6e49c4dccedf075b335550c04ea68b4b8edf2ddb))
* **secureerase:** colorize status badges like baba ([9fe926b](https://git.gecloud.pl/schluggi/baba/commit/9fe926bd481904ff69ced1bff92b5eccec2df03d))
* **secureerase:** hint on failure when device is USB-attached ([8f18411](https://git.gecloud.pl/schluggi/baba/commit/8f184118ddebafc50bcb354f609f19330e280fec))
* **secureerase:** prefer enhanced ATA erase when supported ([603fce6](https://git.gecloud.pl/schluggi/baba/commit/603fce6c449fea6155e188e1e193e3d0e53858f9))
* **secureerase:** show estimated and elapsed erase time ([04195b4](https://git.gecloud.pl/schluggi/baba/commit/04195b45705f9b7e50bed1b4a9c4e2ec603a65f4))

### Bug Fixes

* **secureerase:** clear temporary password after failed erase ([3191518](https://git.gecloud.pl/schluggi/baba/commit/319151871d4719bc45bfe5cf15b7e43b9847f6f4))
* **secureerase:** hide hdparm noise and fail on SG_IO errors ([32a8a6b](https://git.gecloud.pl/schluggi/baba/commit/32a8a6b5a5090066fa4e0e3b642fdba30b93b9b6))
* **secureerase:** hide SG_IO sense-data noise from failures ([f5b0b11](https://git.gecloud.pl/schluggi/baba/commit/f5b0b11a3253a71172d6eaa2c7248edf2bc6ef31))

## [6.4.1](https://git.gecloud.pl/schluggi/baba/compare/6.4.0...6.4.1) (2026-11-25)

### Bug Fixes

* publish release assets as baba-v<version>.deb/rpm ([63f7104](https://git.gecloud.pl/schluggi/baba/commit/63f71043871c750b981f562693e42bafbc0ff4c6))

## [6.4.0](https://git.gecloud.pl/schluggi/baba/compare/6.3.1...6.4.0) (2026-11-25)

### Features

* add --version flag with release date ([c2cebc4](https://git.gecloud.pl/schluggi/baba/commit/c2cebc4347a0a51a0e4934592a85b3fe2f6094b3))
* add Gitea Action to release Debian and RPM packages ([a08cd22](https://git.gecloud.pl/schluggi/baba/commit/a08cd226f95116b309b8a23cf1c280e1d89f8411))
* remove self upgrade ([df074ca](https://git.gecloud.pl/schluggi/baba/commit/df074ca60331f7325bda3b85d5ef93307b2b4f79))

### Bug Fixes

* base semantic-release on existing 6.x tags ([7c6a0d7](https://git.gecloud.pl/schluggi/baba/commit/7c6a0d703ccf2b3b5daf6e5156e8d3d7c0e63725))
* correct colorize, size fallback, and NVMe health checks ([34b2f1a](https://git.gecloud.pl/schluggi/baba/commit/34b2f1a1356761268ecbc45b7ebf86fecdc65d56))
* name release packages baba-v<version>.deb/rpm ([0a14ce8](https://git.gecloud.pl/schluggi/baba/commit/0a14ce8503855d1a6d5e4269c22ce81e28e76947))
* use raw strings for regex patterns to silence SyntaxWarnings ([34e64c6](https://git.gecloud.pl/schluggi/baba/commit/34e64c62e01c8b3a1a9020fc7a6e912df886d94f))

# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
