# workbench-cloud

Installs the AWS, Azure and Google Cloud command-line tools in a way that checks what it downloads, gives you short commands for the ones you use every day, and adds a local AWS Emulator you can start, point your shell at and stop with one command each.

## Why use it

- You work with more than one cloud, and want one command, `wb tools install`, that installs and updates all three CLIs the same way on Linux and macOS.
- You want to know what an installer trusts before it runs as root. The AWS CLI and the AWS Emulator packages are checked against AWS's signing key, Azure's repository against Microsoft's pinned key. The one installer that is not checked, gcloud, says so in the [CLI tools](docs/cli-tools.md#what-each-installer-checks) page.
- You switch between Azure subscriptions often, and want `azss <name>` instead of the full `az account set` command.
- You want to try AWS code without an AWS account or a bill. The AWS Emulator answers AWS API calls on your machine, and `aws-emulator-use` points one shell at it and puts your real settings back afterwards.

## Install

Needs [workbench-core](https://github.com/GingerGraham/workbench-core) only. Only the `full` bundle includes it, so most people add it with `wb add`.

```sh
wb add cloud
```

New to workbench? Start with [Getting started](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/getting-started.md).

## Quick start

```sh
wb tools install aws                 # the AWS CLI, checked against AWS's signing key
wb tools install azure               # the Azure CLI, from your distribution or Microsoft
azl                                  # az login
azsl                                 # list your Azure subscriptions
azss "Acme production"               # switch to one
wb tools install aws-emulator        # the local AWS Emulator
aws-emulator-server --detach         # start an instance, on port 9297 or the next free one
aws-emulator-use 9297                # point this shell at it
aws-emulator-use --off               # put your own AWS settings back
```

## What it does

### The three CLIs

`wb tools install aws`, `azure` and `gcloud` install each CLI, and run again to update it. The AWS CLI is installed from AWS's own installer after its signature is checked. The Azure CLI comes from your distribution where it can, or from Microsoft's repository with only Microsoft's key trusted. gcloud runs Google's installer script, which is not checked. `aws-update` and `az-update` are shortcuts for the update. See [CLI tools](docs/cli-tools.md).

### Azure aliases

`azl`, `azlo`, `azs`, `azsl` and `azss` are short forms of `az login`, `az logout` and the `az account` commands you use to see and change subscription. See [CLI tools](docs/cli-tools.md#azure-aliases).

### The AWS Emulator

`wb tools install aws-emulator` installs AWS's local emulator from its signed package, or builds a container image from it where there is no package for your system. `aws-emulator-server` starts an instance, `aws-emulator-use` points the AWS CLI and SDKs in the current shell at it, `aws-emulator-list` shows what is running, and `aws-emulator-stop` stops it. See [AWS Emulator](docs/aws-emulator.md).

## Guides

| Page | Read it when | In the shell |
|---|---|---|
| [CLI tools](docs/cli-tools.md) | You are installing or updating the AWS, Azure or Google Cloud CLI, or want to know what each installer trusts. | `wb module docs cloud cli-tools` |
| [AWS Emulator](docs/aws-emulator.md) | You want AWS APIs on your own machine, or need to expose an instance to other machines safely. | `wb module docs cloud aws-emulator` |
| [Reference](docs/reference.md) | You want every function, alias, installer, setting and file. | `wb module docs cloud reference` |

## Works with

- [workbench-distro](https://github.com/GingerGraham/workbench-distro): on macOS, `wb tools install brew` installs [Homebrew](https://github.com/GingerGraham/workbench-distro/blob/main/docs/homebrew.md), which the AWS and Azure installers use there.
- [workbench-containers](https://github.com/GingerGraham/workbench-containers): `wb tools install podman` installs the engine the AWS Emulator needs on systems with no package for it. See [Docker and Podman](https://github.com/GingerGraham/workbench-containers/blob/main/docs/engines.md).

## Requirements

- Linux or macOS. On Linux the AWS CLI installer needs `curl`, `unzip`, `gpg` and `gpgv`. The Google Cloud installer needs `curl`.
- `sudo`, or `run0` where `sudo` is not available to you, for the installers that add system packages or run AWS's installer. Nothing else here runs as root.
- For the AWS Emulator, either a Fedora, RHEL or Debian family system that can install packages, or Podman, Docker or Apple's `container` command. The signature check needs `curl`, `gpg` and `gpgv`.

## Working on this module

See [CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md) and [SECURITY.md](SECURITY.md).
