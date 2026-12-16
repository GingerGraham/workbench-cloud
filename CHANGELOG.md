# Changelog

All notable changes to `workbench-cloud` are documented here.

## [Unreleased]

## [1.2.3] - 2026-12-16

### Fixed

- **`aws-emulator-list` no longer sometimes misses a container's port or wrongly clears its tracking files.**
  The check for whether a port belonged to a running container could fail at
  random on a slow or busy machine in a shell with `pipefail` set, so a live container could be listed as
  `foreground/other`, and its pid and bind files removed. It now reads the port
  list directly instead of piping it, so the answer no longer depends on timing.

## [1.2.2] - 2026-12-08

### Changed

- Updating documentation

## [1.2.1] - 2026-11-29

### Changed

- **`wb tools install aws` and `wb tools install azure` on a Mac without Homebrew now say how to get it.**
  The stop used to read only "Homebrew required on macOS". On a host that has
  workbench-distro it now names `wb tools install brew`; anywhere else it links
  https://brew.sh.

## [1.2.0] - 2026-11-25

### Changed

- Refactored for Core API port helpers

## [1.1.0] - 2026-11-24

### Added

- **`wb tools install aws-emulator` installs and updates the AWS Emulator.**
  On rhel and debian family hosts it installs AWS's RPM or DEB. Everywhere
  else (macOS, Arch, SUSE, rpm-ostree, unknown distributions) it builds a
  local image with podman, Docker or Apple's `container`, from the same
  package. Either way the package's signature is checked against AWS's
  signing key before it is used, and it is installed from the checked file.
  Running it again updates to the newest LTS release, does nothing when
  you're current, and never downgrades. `WORKBENCH_AWS_EMULATOR_ROUTE`
  and `WORKBENCH_AWS_EMULATOR_ENGINE` override the choices.
- **`aws-emulator-server`, `aws-emulator-use`, `aws-emulator-list`,
  `aws-emulator-stop` and `aws-emulator-update`.** Start an instance on the
  first free port from 9297, bind it to an address you choose (it asks when
  the host has more than one), and point a shell at it with
  `aws-emulator-use`; `--off` restores your own AWS variables. A
  non-loopback bind with `--auth off` is refused unless you pass
  `--allow-unauthenticated`. See the README for the settings.

## [1.0.3] - 2026-11-22

### Fixed

- **The `az*` aliases (`azl`, `azlo`, `azs`, `azsl`, `azss`) no longer replace an alias or function you already
  have.** They are now defined through workbench-core's
  `workbench_alias_define`. When your shell already uses a name, yours is
  kept and workbench's isn't defined; the first interactive shell says so
  once, and `wb status` lists it. Before, an alias here could silently
  replace a function of the same name, and made `bashsource` fail with
  `syntax error near unexpected token '('` when a file of yours
  re-defined that function. Same names and values when nothing is in the
  way. Needs workbench-core 2.30.0 or later (`core_api: ">=1.10 <2.0"`);
  `wb update core` first.

## [1.0.2] - 2026-11-21

### Fixed

- **`install-aws` no longer runs the installer as root against a directory
  you can write to.** Updating an existing AWS CLI on Linux passed
  `--bin-dir "$(dirname "$(command -v aws)")"` to the installer, run as
  root. If `aws` was in `~/.local/bin`, or in a `PATH` directory you control,
  that was a root write into a place you could redirect. It now resolves
  the directory and checks it and every parent up to `/`: each must be
  owned by root and not writable by any user, nor by a group you belong to
  (a root-owned group-writable directory such as Debian's `root:staff`
  `/usr/local` is fine if you aren't in that group). If the check fails,
  it stops before downloading or elevating anything, says which directory
  and why, and tells you to remove that `aws` or update it manually. The
  resolved directory is what gets passed to `--bin-dir`. Adds
  `tests/check-aws-bin-dir.sh`.

### Changed

- **Agent and contributor guidance covers the stale-base CHANGELOG trap
  (workbench-core D115).** `AGENTS.md`, `.github/copilot-instructions.md`,
  `CONTRIBUTING.md`, the PR template and the conventional-commits skill
  checklist now say to check, before opening a PR and before any later
  push, that a release which landed on `main` since you branched hasn't
  left your `[Unreleased]` entry inside the released section, and to look
  at the Release run after merging.

## [1.0.1] - 2026-11-12

### Fixed

- **No more host aliases inside module code (workbench-core D110).** A bare
  `cd` or `cat` in `shell/installers.sh` ran whatever the host profile
  aliased it to, because an alias is baked into a function when the
  function is defined. They are now `builtin cd` and `command cat`. Adds
  `tests/check-no-bare-cd.sh` and `tests/check-cd-wrapper.sh` to keep it
  that way.

### Changed

- **Bug report template asks for OS family and environment separately.**
  The single "Platform" dropdown is replaced by an "Operating system"
  dropdown (Fedora/RHEL, Debian/Ubuntu, Arch, SUSE, other Linux, macOS),
  an optional distribution and version field, and an "Environment"
  dropdown (directly on the OS, container, or WSL2), so a report says
  which distro it ran on and whether that was WSL2 or a container.

## [1.0.0] - 2026-10-27

### Fixed

- **`get-cloud-functions` lists the module's names in zsh.** The
  hand-written getter used `BASH_SOURCE` inside a function, which zsh
  doesn't set, so in zsh it printed `(none)`. It's gone; workbench-core
  now generates the getter from the manifest (its `docs/decisions-log.md`
  D89). Its headers read `AWS/Azure/GCP CLI helpers — functions:` and
  `… — aliases:`, and `get-cloud-functions` no longer lists itself.
- **Listings say what the `az*` aliases and `az-update` need.** Hidden on
  a host without `az`, they now show `az (Azure CLI)` and point at
  `wb tools install azure`. Before, the hint named an `az` installer that
  doesn't exist.
- **The Arch fallback of `wb tools install azure` reports a failed
  build.** A failed `makepkg` returned success.

### Added

- **gcloud is on `PATH` in a new shell.** New `shell/gcloud.sh`
  (`tier: env`) adds `~/google-cloud-sdk/bin` when it exists, so you no
  longer edit `settings.sh` after `wb tools install gcloud`.
- **README: "What installers verify"**, per installer and platform.
  gcloud's installer is Google's vendor script, run unverified
  (accepted).

### Changed

- **BREAKING: AUR installs are opt-in** (workbench-core `docs/decisions-log.md`
  D100). On Arch, `wb tools install azure` builds the AUR `azure-cli`
  package only with `WORKBENCH_ALLOW_AUR=true` in
  `~/.config/workbench/local/settings.sh`. Without it, it prints
  `yay -S azure-cli` for you to run and fails. Without yay it now checks
  for `git` before cloning.
- **`core_api` requirement raised to `>=1.8 <2.0`**, for core-generated
  getters (`CORE_API_VERSION` 1.8).

## [0.3.3] - 2026-10-26

### Fixed

- **`aws-update` and `az-update` work.** They called `install-aws` /
  `install-azure` directly, but installer files are never loaded into
  your shell, so both failed with `command not found`. They now run
  `wb tools install aws` / `wb tools install azure`. The README no longer
  points at the removed `wb tools update`. Required by workbench-core's
  module CI clean-shell check (its `docs/decisions-log.md` D94).

## [0.3.2] - 2026-10-10

### Fixed

- **`install-azure` trusts only the pinned Microsoft key, from a local
  copy.** Previously the whole downloaded `microsoft.asc` was imported
  (rpm) or dearmored into the apt keyring once it merely contained the
  pinned key, so any extra key in that file was trusted too, and the
  dnf repo file kept a remote `gpgkey=` URL that a later `dnf` would
  import from. Now only the pinned key is extracted and installed
  (`RPM-GPG-KEY-workbench-azure-cli` for the dnf/yum repo,
  `RPM-GPG-KEY-workbench-microsoft` on SUSE, and
  `/etc/apt/keyrings/microsoft.gpg` on Debian), and the `azure-cli` repo
  file points at the local copy with `includepkgs=azure-cli`. Closes security review follow-ups R1 and R2
  for the Azure CLI repository (workbench-core D79).

### Changed

- **`core_api` requirement raised to `>=1.5 <2.0`** — needs
  `workbench-core`'s pinned-key install helpers (`CORE_API_VERSION` 1.5).

## [0.3.1] - 2026-09-25

### Fixed

- **`install-azure` verifies Microsoft's `packages.microsoft.com` signing
  key against a pinned fingerprint before trusting it**, on every distro
  (rhel/debian/suse) — previously any key served from that URL was
  trusted unconditionally. Fedora now prefers its own signed `azure-cli`
  package over Microsoft's third-party repo, falling back to it only if
  unavailable. The rhel repo file now also sets `includepkgs=azure-cli`
  to scope the third-party repo to that one package, and the suse
  refresh no longer auto-imports keys for every configured repo. Closes
  security review M4.
- **`install-aws` verifies the AWS CLI installer's PGP signature before
  running it as root** — the download previously ran unverified. Uses a
  throwaway keyring against an embedded, pinned AWS CLI Team key; refuses
  to install on a bad or missing signature. Closes security review M3.

### Changed

- **`core_api` requirement raised to `>=1.4 <2.0`** — `install-azure`'s
  key-pinning above needs `workbench-core`'s new `_wb_key_has_fingerprint`
  install helper (`CORE_API_VERSION` 1.4).

## [0.3.0] - 2026-09-23

### Added

- **Manual `workflow_dispatch` release override.** `release.yml` now
  accepts a `bump_type` (patch/minor/major) input to force a release
  through `workbench-core`'s reusable `module-release.yml`, regardless of
  what Conventional Commits since the last tag would compute — a floor,
  never a downgrade of a higher severity already pending. Manual dispatch
  only runs from `main`. See `workbench-core`'s `docs/decisions-log.md` D67.

## [0.2.2] - 2026-09-16

### Fixed

- **`get-cloud-functions` no longer lists `aws-update`, `az-update`, or
  `az`'s aliases (`azl`, `azlo`, `azs`, `azsl`, `azss`) on hosts missing
  the corresponding CLI** — these were already self-gated undefined at
  the file level (`command -v aws`/`command -v az` guards), but the
  getter's static-grep listing couldn't see that runtime guard and
  listed them regardless. Declares `_wb_declare_availability` predicates
  for each, per `workbench-core`'s shared `_<name>-available` convention
  (`workbench-core`'s `docs/module-authoring.md`, once merged — this repo
  has no `docs/` directory of its own).

## [0.2.1] - 2026-09-15

### Added

- **Agent-instruction files** (`AGENTS.md`, `CLAUDE.md`,
  `.github/copilot-instructions.md`,
  `.claude/skills/conventional-commits/SKILL.md`) — ports
  `workbench-core`'s D32 agent-instruction topology to this repo. See
  `workbench-core`'s `docs/decisions-log.md` D58.
- **Repo governance files** (`.github/PULL_REQUEST_TEMPLATE.md`,
  `.github/ISSUE_TEMPLATE/{bug_report,feature_request,config}.yml`,
  `.github/CODEOWNERS`, `CONTRIBUTING.md`, `SECURITY.md`) — ports
  `workbench-core`'s D31 governance-file topology to this repo,
  piloted on `workbench-git` first. See `workbench-core`'s
  `docs/decisions-log.md` D60.

### Fixed

- **`install-gcloud` no longer pipes the Google Cloud SDK install script
  straight into `bash`** — it now downloads to a temp file via
  `_download_file_robust`, verifies the download landed and is non-empty,
  then executes the file. Closes a `scan-patterns` CI finding
  (remote-script-execution pattern).

## [0.2.0] - 2026-09-09

- Added `installed-aws`, `installed-azure`, `installed-gcloud` — reports
  install status to `wb tools upgrade`/`list --status` (workbench-core
  §12 D43).

## [0.1.0] - 2026-09-09

### Added

- Initial decomposition from `workbench-precursor` (Wave C): `aws-update`,
  `az*` aliases + `az-update`, and `install-aws`/`install-azure`/
  `install-gcloud`, split out of the precursor's grab-bag `installers-iac.sh`
  (despite that file's name, these three are cloud-CLI installers, not IaC).

### Changed

- `install-gcloud` drops the precursor's `_restore_managed_shell_files`
  call — that workaround reset git-tracked rc-file symlinks after Google's
  installer script touched them; `workbench-core`'s rc files are plain
  stubs, never a live git working tree, so the problem it solved doesn't
  exist here.
- `WORKBENCH_OS`/`WORKBENCH_DISTRO`/`WORKBENCH_ARCH` replace
  `DOTFILES_OS`/`DOTFILES_DISTRO`.

### Fixed

- `get-cloud-functions` moved ahead of `shell/aws.sh`'s `command -v aws`
  guard — it's the module's sole registered getter, so on an Azure-only
  machine (no `aws` CLI) it was previously never defined, making `azure.sh`'s
  `az*` aliases/`az-update` unenumerable via `wb functions`.
- `install-azure`'s macOS branch now propagates `_azure-install-mac`'s exit
  status instead of always returning success.
