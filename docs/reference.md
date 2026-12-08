# Reference

Every function, alias, installer, setting and file this module provides. Functions link to the page that explains them.

## Functions

| Function | What it does | Explained in |
|---|---|---|
| `aws-update` | Runs `wb tools install aws`. Defined once `aws` is installed. | [CLI tools](cli-tools.md#aws-cli) |
| `az-update` | Runs `wb tools install azure`. Defined once `az` is installed. | [CLI tools](cli-tools.md#azure-cli) |
| `aws-emulator-server [-b\|--bind <ip>\|all] [-p\|--port <port>] [-d\|--detach] [--allow-unauthenticated] [-- <emulator options>]` | Starts an AWS Emulator instance. | [AWS Emulator](aws-emulator.md#starting-an-instance) |
| `aws-emulator-use [<port>]` | Points the current shell's AWS CLI and SDKs at an instance. | [AWS Emulator](aws-emulator.md#using-an-instance) |
| `aws-emulator-use --off` | Puts the shell's AWS variables back as they were. | [AWS Emulator](aws-emulator.md#using-an-instance) |
| `aws-emulator-list` | Lists the instances workbench can see, and whether they answer. | [AWS Emulator](aws-emulator.md#listing-and-stopping) |
| `aws-emulator-stop <port> \| --all` | Stops one instance, or every one it can see. | [AWS Emulator](aws-emulator.md#listing-and-stopping) |
| `aws-emulator-update` | Runs `wb tools install aws-emulator`. | [AWS Emulator](aws-emulator.md#installing-and-updating) |
| `get-cloud-functions` | Lists the functions and aliases this module defines. | |

`wb functions` shows everything above, and lists the commands that are waiting for a tool. The five `aws-emulator-*` commands are defined once `aws-emulator`, `podman`, a `docker` command, or on macOS Apple's `container`, is on `PATH`. A command that needs the emulator but cannot find the package or the image says so and names `wb tools install aws-emulator`.

## Aliases

An alias is not defined when your shell already has an alias or function of that name. Yours is kept, and `wb status` lists what was left alone.

| Alias | Runs | Defined when |
|---|---|---|
| `azl` | `az login` | `az` is installed. |
| `azlo` | `az logout` | The same. |
| `azs` | `az account show` | The same. |
| `azsl` | `az account list --output table` | The same. |
| `azss` | `az account set --subscription` | The same. |

They are explained in [CLI tools](cli-tools.md#azure-aliases).

## Installers

Run installers with `wb tools install <name>`. Running the command again upgrades the tool, and `wb tools upgrade <name>` does the same. `wb tools list --status` shows which are installed. [Commands](https://github.com/GingerGraham/workbench-core/blob/main/docs/guide/commands.md#wb-tools) in the core guide explains `wb tools`. On macOS, an installer that needs Homebrew stops without it, and names `wb tools install brew` when workbench-distro is installed.

"Checked" means the download is compared with a signature from its vendor, and the installer stops if it fails. A pinned key is one the installer accepts only when its fingerprint matches.

| Installer | Installs | Verification | Explained in |
|---|---|---|---|
| `aws` | The AWS CLI v2. Homebrew on macOS. | **Checked** on Linux against AWS's signing key. Homebrew's own checks on macOS. | [CLI tools](cli-tools.md#aws-cli) |
| `azure` | The Azure CLI (`az`). | Fedora's signed repositories on Fedora. Microsoft's pinned key on RHEL family, Debian family and SUSE. Homebrew on macOS. Arch needs `WORKBENCH_ALLOW_AUR=true`. pip on any other Linux. | [CLI tools](cli-tools.md#azure-cli) |
| `gcloud` | The Google Cloud CLI, in `~/google-cloud-sdk`. | **None.** Google's installer script runs unchecked. | [CLI tools](cli-tools.md#google-cloud-cli) |
| `aws-emulator` | The AWS Emulator, as AWS's package or a locally built image. | **Checked** against AWS's "SSM Publishing" key. | [AWS Emulator](aws-emulator.md#installing-and-updating) |

The installers run `sudo`, or `run0` where `sudo` is not available to you, for the steps that add packages, and for AWS's own installer. Nothing else here runs as root.

## Settings

Settings go in `~/.config/workbench/local/settings.sh` (`wb settings edit`).

| Name | Default | Effect |
|---|---|---|
| `WORKBENCH_AWS_EMULATOR_ROUTE` | `auto` | `auto`, `package` or `container`. See [AWS Emulator](aws-emulator.md#how-it-works). |
| `WORKBENCH_AWS_EMULATOR_ENGINE` | The first installed | `podman`, `docker` or `apple`. |
| `WORKBENCH_AWS_EMULATOR_BIND` | Ask, else `127.0.0.1` | The address instances listen on. An IPv4 address of this machine, or `all` for `0.0.0.0`. |
| `WORKBENCH_AWS_EMULATOR_PORT` | `9297` | Where the search for a free port starts. It tries 100 ports. |
| `WORKBENCH_AWS_EMULATOR_MEMORY` | `2g` | The memory limit, and the swap limit, for container instances. |
| `WORKBENCH_ALLOW_AUR` | `false` | `true` lets the `azure` installer build the AUR package on Arch. Not specific to this module. |
| `XDG_STATE_HOME` | `~/.local/state` | Where the records of detached instances go. |

`EMULATOR_TELEMETRY=off` is a setting of the emulator itself, for native instances. See [AWS Emulator](aws-emulator.md#network-access).

### Variables `aws-emulator-use` changes

It saves each of these before the first change, and `--off` restores them.

`AWS_ENDPOINT_URL`, `AWS_SHARED_CREDENTIALS_FILE`, `AWS_CONFIG_FILE`, `AWS_CA_BUNDLE`, `AWS_EC2_METADATA_DISABLED`, `AWS_DISABLE_HOST_PREFIX_INJECTION`, `AWS_REGION`, `AWS_DEFAULT_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` and `AWS_PROFILE`.

The last four are unset while an emulator is in use.

## Files

| File or folder | Who owns it | Does an update touch it? |
|---|---|---|
| The module's shell files | workbench, loaded at shell start | Yes. Do not edit them. |
| `~/.config/workbench/local/settings.sh` | You | No |
| `~/google-cloud-sdk/` | The `gcloud` installer, and gcloud itself | Only by running the installer again, or `gcloud components update` |
| `~/.aws/emulator/<port>/` | The emulator. Holds `config`, `ca.pem` and, with authentication on, `emulator_credentials`. | No |
| `${XDG_STATE_HOME:-~/.local/state}/workbench/cloud/aws-emulator/<port>.pid`, `.log`, `.bind` | The module. One set per detached or running instance. | No. Deleted by `aws-emulator-stop`, and cleaned up by `aws-emulator-list` when the process is gone. |
| `workbench-aws-emulator:latest` and `workbench-aws-emulator:<version>` | The container route's image, in your engine | Only by running the installer again |
| `/etc/apt/keyrings/microsoft.gpg`, `/etc/apt/sources.list.d/azure-cli.list` | The `azure` installer on Debian family systems | Only by running the installer again |

Removing the module (`wb remove cloud`) does not uninstall any CLI or the emulator, does not stop an instance and does not touch your `settings.sh`.

## Related

- [CLI tools](cli-tools.md) and [AWS Emulator](aws-emulator.md): the concepts behind these entries.
