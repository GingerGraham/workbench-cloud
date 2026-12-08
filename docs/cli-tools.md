# CLI tools

This page covers installing and updating the AWS, Azure and Google Cloud command-line tools, what each installer trusts, and the Azure aliases. Read it before you run an installer on a machine you care about, and when an installer stops with a message.

## The problem

Each cloud ships its command-line tool in a different way. AWS provides an installer bundle, Microsoft a package repository, Google an installer script. Following each vendor's page by hand means different commands per machine, and nothing that tells you later how a tool got there or how to update it.

Some of those steps run as root, and each one decides, quietly, whom to trust. A download is only safe to run if something proves it came from the vendor. This module uses the same commands on every machine, and says what each one checks before it runs anything as root.

## How it works

Each CLI has an installer, run with `wb tools`:

```sh
wb tools install aws
wb tools install azure
wb tools install gcloud
```

Running the same command again updates the tool. `wb tools upgrade <name>` updates a tool that is already installed, and `wb tools list --status` shows which installers have run. [Commands](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/commands.md#wb-tools) in the core guide explains `wb tools`.

`aws-update` and `az-update` run `wb tools install aws` and `wb tools install azure`. They exist only once the CLI is installed, so they update and never do a first install. Until then, `wb functions` lists them as waiting for the tool. gcloud has no such shortcut. Run `wb tools install gcloud` again, or `gcloud components update`.

Installers that add system packages run those steps as root, through `sudo`, or `run0` where `sudo` is not available to you. The AWS installer also runs AWS's installer as root. The rest of each installer runs as you.

### What "checked" means

"Checked" means the downloaded file is compared with a signature or digest from its vendor, and the installer stops if the comparison fails. A signature check against a key that ships inside the module proves the file was signed by the vendor's key. It does not prove the vendor's release is free of faults. A key that is pinned is one the installer accepts only if its fingerprint matches the one written in the installer, so a repository cannot swap it for another.

## AWS CLI

```sh
wb tools install aws
aws --version
```

### Linux

The installer downloads AWS's CLI v2 installer zip and its detached signature. It checks the signature against AWS's signing key, which is written into the module's installer. It uses `gpgv` and a throwaway keyring, so your own GnuPG keyring is never read or changed. If the check fails, the installer stops and runs nothing.

It needs `curl`, `unzip`, `gpg` and `gpgv`, and stops if any is missing. It supports x86-64 and ARM (aarch64).

AWS extends the signing key's expiry from time to time. If the check fails with an expired-key message, update this module, which carries the refreshed key.

**A new install** runs AWS's installer as root with its default options.

**Updating an `aws` that is already installed** runs AWS's installer as root with `--update` and the directory your existing `aws` lives in as `--bin-dir`. It does this only if that directory and every parent of it, up to `/`, meet all three conditions:

- It is owned by root.
- It is not writable by everyone.
- It is not writable by a group you belong to.

The check runs before anything is downloaded. If any directory fails, the installer stops and changes nothing, and the message names the directory and the reason. The rule exists because a root install into a directory you can write to could be redirected, for example by replacing a directory with a link. A directory owned by root and writable by a group you are not in is accepted, such as Debian's `/usr/local`, which is `root:staff`. If you are in `staff`, it is refused.

The installer also stops when `aws` resolves to a shell function or an alias, because it cannot tell where to update. Remove or rename that first.

If the check refuses your `aws`, remove that `aws`, or update it by hand, and then run the installer again for a clean install.

### macOS

The installer uses Homebrew: `brew install awscli`, or `brew upgrade awscli` when `aws` is already installed. It stops with a message if Homebrew is missing. With [workbench-distro](https://github.com/GingerGraham/workbench-distro) installed, the message names `wb tools install brew`, which is explained in [Homebrew](https://github.com/GingerGraham/workbench-distro/blob/main/docs/homebrew.md).

## Azure CLI

```sh
wb tools install azure
az login
```

The installer prints `az login` when it finishes. The route depends on the system.

| System | What the installer does |
|---|---|
| Fedora | Installs `azure-cli` from Fedora's own repositories. If that fails, it warns and falls back to Microsoft's repository, as for other RHEL family systems. |
| RHEL family | Adds Microsoft's `azure-cli` repository. Only Microsoft's key is imported, and it is accepted only if its fingerprint is `BC528686B50D79E339D3721CEB3E94ADBE1229CF`. The repository is limited to the `azure-cli` package. The repository file is rewritten on every run. Then installs with `dnf`, or `yum` where there is no `dnf`. |
| Debian family | Installs `apt-transport-https`, `ca-certificates`, `curl`, `gnupg` and `lsb-release`. Writes Microsoft's key, only if the fingerprint matches, to `/etc/apt/keyrings/microsoft.gpg`, and the repository to `/etc/apt/sources.list.d/azure-cli.list`, with `signed-by` set to that key. Then installs `azure-cli`. It stops if it cannot find the release's codename. |
| SUSE | Imports Microsoft's pinned key, adds a `zypper` repository named `azure-cli` if there is none, and installs `azure-cli` from it. |
| Arch | Off by default, because Arch has no official package and the AUR package is a build script nobody at workbench has reviewed. See below. |
| macOS | `brew install azure-cli`, or `brew upgrade azure-cli` when `az` is already installed. |
| Any other Linux | Falls back to `pip install --user --upgrade azure-cli`, with a warning. This is a last resort. pip's own checks are all there are. |

The fallback to `pip` happens only on a system the module does not recognise. A failure on a recognised system is reported, and nothing is retried with pip, so you do not end up with a system package and a pip copy together.

### Arch

On Arch the installer prints `yay -S azure-cli` and stops, unless you allow AUR installs. To allow them, add this to `settings.sh` (`wb settings edit`):

```sh
WORKBENCH_ALLOW_AUR=true
```

With that set, the installer runs `yay -S --noconfirm azure-cli`. If `yay` is not installed, it clones the package from `aur.archlinux.org` and runs `makepkg -si --noconfirm`, which needs `git`. An AUR package is a build script that runs as you and then installs as root, and with `--noconfirm` you are not asked to read it first.

## Google Cloud CLI

```sh
wb tools install gcloud
```

The installer downloads Google's installer script from `https://sdk.cloud.google.com` to a temporary file, and runs it with `--disable-prompts`. The SDK goes into `~/google-cloud-sdk`. The script is **not checked**: Google publishes no checksum or signature for it, so the installer runs what the download returns. The installer needs `curl`, and prints `gcloud init` when it finishes.

Start a new shell afterwards. The module adds `~/google-cloud-sdk/bin` to `PATH` when that folder exists, at the front, so that copy of `gcloud` is found before one that is installed elsewhere.

Running the installer again depends on where your `gcloud` is:

- At `~/google-cloud-sdk/bin/gcloud`, it runs `gcloud components update --quiet`.
- Anywhere else, such as a package from your distribution or Homebrew, it leaves it alone and says to update it with that package manager. Google's component manager is turned off for those installs.

## Azure aliases

These are defined when `az` is installed.

| Alias | Runs | Use it to |
|---|---|---|
| `azl` | `az login` | Sign in. |
| `azlo` | `az logout` | Sign out. |
| `azs` | `az account show` | See which subscription is current. |
| `azsl` | `az account list --output table` | List your subscriptions. |
| `azss` | `az account set --subscription` | Switch subscription. Add the name or ID. |

```sh
azsl
azss "Acme production"
azs
```

An alias is not defined when your shell already has an alias or function of that name. Yours is kept, and `wb status` lists what was left alone.

## What each installer checks

| Installer | Source | Verification |
|---|---|---|
| `aws` on Linux | AWS's CLI v2 installer zip | Detached signature checked against AWS's signing key, which is written into the installer. |
| `aws`, `azure` on macOS | Homebrew | Homebrew's own checks. |
| `azure` on Fedora | Fedora's repositories | `dnf`'s signature check. |
| `azure` on RHEL family, Debian family and SUSE | `packages.microsoft.com` | Only Microsoft's key is trusted, and only if its fingerprint matches. The repository is limited to `azure-cli`. |
| `azure` on Arch | AUR `azure-cli` | Off unless `WORKBENCH_ALLOW_AUR=true`. An AUR package is an unreviewed build script. |
| `azure` on any other Linux | pip, user site | pip's own checks only. |
| `gcloud` | Google's installer script | **None.** The script runs unverified. |
| `aws-emulator` | AWS's package, or an image built from it | See [AWS Emulator](aws-emulator.md#what-the-installer-checks). |

## Files and undoing it

| What | Where | Who removes it |
|---|---|---|
| AWS CLI, Linux | Where AWS's installer puts it, with `aws` in the directory it chooses. An update keeps your existing directory. | You. AWS documents how to uninstall it. |
| AWS CLI, Azure CLI on macOS | Homebrew | `brew uninstall awscli`, `brew uninstall azure-cli`. |
| Azure CLI, packages | Your package manager | `dnf remove azure-cli`, `apt-get remove azure-cli` or `zypper remove azure-cli`. |
| Azure CLI, Debian family | `/etc/apt/keyrings/microsoft.gpg`, `/etc/apt/sources.list.d/azure-cli.list` | You, if you no longer want Microsoft's repository. The installer leaves both in place. |
| Azure CLI, pip fallback | pip's user site | `pip uninstall azure-cli` |
| gcloud | `~/google-cloud-sdk` | You delete the folder. Nothing else is removed. |

`wb remove cloud` stops loading the aliases and the `PATH` entry. It does not uninstall any CLI.

## Related

- [AWS Emulator](aws-emulator.md): run AWS's API on your own machine.
- [Reference](reference.md): every function, alias, installer and setting.
- [Homebrew](https://github.com/GingerGraham/workbench-distro/blob/main/docs/homebrew.md): the macOS route for `aws` and `azure`.
