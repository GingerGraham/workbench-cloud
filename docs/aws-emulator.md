# AWS Emulator

This page covers installing the AWS Emulator, starting and stopping instances, pointing a shell at one, and what to know before you let another machine reach one. Read it when you want AWS API calls to work on your own machine, with no AWS account and no bill.

## The problem

You are writing something that calls AWS, such as a script, a Terraform module or an application. To test it you need somewhere to send the calls. The real account costs money, can be changed by mistake, and needs credentials on the machine you test from.

The AWS Emulator is AWS's own program that answers AWS API calls locally. Using it by hand has its own steps: install the right package, pick a free port, find the instance's files, set a dozen environment variables so the CLI and your SDKs talk to it, and then put your real settings back. This module does those steps with five commands, and checks the download before anything is installed.

## How it works

An **instance** is one running emulator on one **port**. You can run several, each on its own port. Each instance writes its files into `~/.aws/emulator/<port>/`: a `config` file for the AWS CLI, a `ca.pem` that clients need to trust its certificate, and, when authentication is on, an `emulator_credentials` file.

There are two ways to get the emulator, called **routes**.

| Route | What you get | Used on |
|---|---|---|
| `package` | AWS's RPM or DEB, installed as a normal package. Instances are native processes. | Linux in the RHEL and Debian families, where packages can be installed. |
| `container` | An image built on your machine from the same package. Instances are containers. | Everything else: macOS, Arch, SUSE, other Linux, and rpm-ostree systems such as Silverblue. |

`auto` chooses the route for you. Set `WORKBENCH_AWS_EMULATOR_ROUTE` to `package` or `container` to override it, for example to run containers on a Fedora machine.

The container route needs an engine. Workbench tries Podman, then the real Docker (the `podman-docker` shim does not count), then Apple's `container` command on Apple silicon, and never installs an engine for this tool. AWS documents Docker only. Podman and Apple's `container` build and run the same Dockerfile, but AWS has not tested them. On a machine with no engine, install one first: see [Docker and Podman](https://github.com/GingerGraham/workbench-containers/blob/main/docs/engines.md).

## Walkthrough

```sh
wb tools install aws-emulator
aws-emulator-server --detach
aws-emulator-use 9297
aws s3 mb s3://demo
aws s3 ls
aws-emulator-use --off
aws-emulator-stop 9297
```

1. The installer downloads the package, checks its signature and installs it, or builds the image.
2. `aws-emulator-server --detach` starts an instance in the background, and waits until it answers. A first start takes about ten seconds. It prints the address and the `aws-emulator-use` command to run.
3. `aws-emulator-use 9297` changes the AWS variables in this shell only. `aws` commands now go to the instance.
4. `aws-emulator-use --off` puts your own variables back. `aws-emulator-stop 9297` stops the instance.

Open a second terminal and the commands there still talk to real AWS, because `aws-emulator-use` changes only the shell it ran in.

## Installing and updating

```sh
wb tools install aws-emulator
```

Run the same command to update. It compares the installed version with the highest in AWS's published version list, does nothing when they match, and never downgrades. If the list cannot be read, it warns and installs the latest long-term-support (LTS) package. A running instance keeps its old version until you restart it.

### Package route

The installer needs `curl`, `gpg` and `gpgv`, `sudo` (or `run0`), and `dnf` or `yum` on RHEL family systems (this includes Fedora), `apt-get` on Debian family systems. It downloads the package and its detached signature, checks them, and installs the checked local file with the package manager, by its full path. It never asks the package manager to fetch the package itself, because that would download a second copy that nothing had checked.

If the versioned file cannot be downloaded, it tries AWS's `latest` package once, with a warning. A failed signature check is never retried.

### Container route

The installer builds `workbench-aws-emulator:latest`. It checks the same RPM on your machine first, and then copies it into the image. The Dockerfile is AWS's, except that it copies the checked file where AWS's version downloads one, which would skip the check.

The base image is Amazon Linux 2023 minimal from AWS's public registry, pulled by tag each time. A rebuild therefore picks up Amazon Linux's updates. The image gets two tags, `:latest` and its version, such as `:1.0.598`. When a new version replaces an old one, the old version's tag is removed, unless a container still uses it.

If an engine is installed but not answering, the installer says how to start it: `podman machine start` on macOS, Docker Desktop, or `container system start`. Apple's `container` runs only on Apple silicon.

### What the installer checks

Both routes check the RPM or DEB against a detached signature from AWS, using the "SSM Publishing" key that is written into the installer. The check uses `gpgv` with a throwaway keyring, so your own GnuPG keyring is never read or changed. If it fails, nothing is installed or built. The key's fingerprint is in the installer file, and AWS's user guide lists it under "Verify the package". If checks start failing with an unknown-key or expired-key message, update this module.

The container route trusts the base image only as far as its tag. It is not pinned to a digest.

## Starting an instance

```sh
aws-emulator-server [-b|--bind <ip>|all] [-p|--port <port>] [-d|--detach]
                    [--allow-unauthenticated] [-h|--help] [-- <emulator options>]
```

Without `--detach` the instance runs in your terminal until you press Ctrl+C. In another shell, run `aws-emulator-use <port>`.

| Option | Meaning |
|---|---|
| `-b`, `--bind <ip>` | The address to listen on. `all` means `0.0.0.0`. |
| `-p`, `--port <port>` | The port, from 1024 to 65535. It stops if the port is in use. |
| `-d`, `--detach` | Run in the background, and wait up to 30 seconds for the instance to answer. If it does not, the last 20 lines of its log are printed and it is stopped. |
| `--allow-unauthenticated` | Allow a non-loopback address with authentication off. See [Network access](#network-access). |
| `-- <options>` | Everything after `--` goes to the emulator, for example `-- --idle-timeout 600 -t off`. |

`--bind` and `--port` after `--` are refused, because the module sets them.

**The port.** Without `--port`, the first free port from 9297 is used, out of 100 tried. `WORKBENCH_AWS_EMULATOR_PORT` moves where the search starts.

**The address.** The order is `--bind`, then `WORKBENCH_AWS_EMULATOR_BIND`, then a question, then `127.0.0.1`. The question is asked only when this machine has an address other than loopback and a terminal is available. It lists the addresses, with `127.0.0.1` as the default, and tells you which setting skips the question next time.

**Containers.** The container is named `workbench-aws-emulator-<port>`. It runs with a memory limit (`WORKBENCH_AWS_EMULATOR_MEMORY`, default `2g`), and `~/.aws/emulator` is shared with it so the instance's files appear on your machine, owned by you. Where SELinux is enabled the share is labelled so that several instances can use it.

## Using an instance

```sh
aws-emulator-use [<port>]
aws-emulator-use --off
```

With no port, `aws-emulator-use` picks the instance if exactly one answers. With none or several, it lists them and asks you to name a port.

It sets these variables in the current shell:

| Variable | Value |
|---|---|
| `AWS_ENDPOINT_URL` | `https://<host>:<port>` |
| `AWS_CONFIG_FILE` | The instance's `config` file, so your usual profiles are not read |
| `AWS_SHARED_CREDENTIALS_FILE` | The instance's `emulator_credentials`, when it has one. With authentication off there is none, and the variable is left as it was. |
| `AWS_CA_BUNDLE` | The instance's `ca.pem` |
| `AWS_REGION`, `AWS_DEFAULT_REGION` | `us-east-1` |
| `AWS_EC2_METADATA_DISABLED`, `AWS_DISABLE_HOST_PREFIX_INJECTION` | `true` |

It unsets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` and `AWS_PROFILE`, and prints that it did. Your real credentials cannot be used by this shell until you run `aws-emulator-use --off`.

Before the first change, the original values of every one of these variables are saved in the shell, unexported, so a child program never sees them. `--off` restores each one, and removes the ones that were not set before. Running `aws-emulator-use` again with another port re-points the shell without overwriting the saved originals. `aws-emulator-use --off` in a shell that is not using an emulator says so and does nothing.

## Listing and stopping

```sh
aws-emulator-list
aws-emulator-stop <port>
aws-emulator-stop --all
```

`aws-emulator-list` prints one line per instance it can see:

```text
PORT   BIND            ROUTE      MODE              STATE
9297   127.0.0.1       package    detached          healthy
```

| Column | Values |
|---|---|
| `ROUTE` | `package`, `container`, or `-` when it cannot tell. |
| `MODE` | `detached` for a native instance started with `--detach`, `container` for a container, `foreground/other` for anything else. |
| `STATE` | `healthy` when the instance answers, `not answering`, or `stale files (left by a crash)` when only files are left. |

Workbench finds instances from three places: the records detached instances leave, the containers of your engine, and the folders in `~/.aws/emulator`. Listing also removes records whose process is gone.

`aws-emulator-stop <port>` stops a detached native instance, or a running container named for that port. A native instance that runs in a terminal is stopped with Ctrl+C in that terminal, and `aws-emulator-stop` says so. A detached process gets a TERM signal and up to 10 seconds to exit. `aws-emulator-stop --all` stops every detached or container instance it can see. With no argument, it prints its usage.

## Network access

By default an instance listens on `127.0.0.1`, which only your machine can reach. Binding another address makes the instance reachable from other machines on that network. The emulator's resource endpoint ports, which check no request signature, are open there too.

- A non-loopback bind with authentication off (`-- --auth off`) is refused, unless you also pass `--allow-unauthenticated`.
- Any non-loopback bind prints a warning. On the package route, binding `0.0.0.0` also warns that AWS recommends it only inside a container.
- Apple's `container` forwards ports from the loopback address only, so a non-loopback bind is refused on that engine. Use Podman or Docker.
- Workbench never changes firewall rules. With firewalld running, `aws-emulator-server` prints the `firewall-cmd` line that opens the port until the next reboot.
- The emulator's certificate lists `localhost`, `127.0.0.1` and `::1`. A native instance bound to a specific address adds that address. Binding `0.0.0.0`, and container instances, do not add one. A client on another machine needs the instance's `~/.aws/emulator/<port>/ca.pem`, and the host name check can still fail for an address that is not in the list.
- The emulator sends telemetry by default. Turn it off for one instance with `aws-emulator-server -- -t off`, or set `EMULATOR_TELEMETRY=off` for native instances.

## Settings

Set these in `~/.config/workbench/local/settings.sh` (`wb settings edit`).

| Setting | Default | Meaning |
|---|---|---|
| `WORKBENCH_AWS_EMULATOR_ROUTE` | `auto` | `auto`, `package` or `container`. Any other value is an error. |
| `WORKBENCH_AWS_EMULATOR_ENGINE` | The first installed | `podman`, `docker` or `apple`. Any other value is an error. |
| `WORKBENCH_AWS_EMULATOR_BIND` | Ask, else `127.0.0.1` | An IPv4 address of this machine, or `all` for `0.0.0.0`. |
| `WORKBENCH_AWS_EMULATOR_PORT` | `9297` | Where the search for a free port starts. |
| `WORKBENCH_AWS_EMULATOR_MEMORY` | `2g` | The memory limit for container instances. Swap is limited to the same figure. |

## Files and undoing it

| What | Where |
|---|---|
| The package | Installed by `dnf`, `yum` or `apt-get` |
| The image | `workbench-aws-emulator:latest` and `workbench-aws-emulator:<version>` in your engine |
| Instance files | `~/.aws/emulator/<port>/` |
| Records of detached instances: a `.pid`, a `.log` and a `.bind` file per port | `${XDG_STATE_HOME:-~/.local/state}/workbench/cloud/aws-emulator/` |

To remove it:

```sh
sudo dnf remove aws-emulator          # or: sudo apt-get remove aws-emulator
podman rmi workbench-aws-emulator:latest workbench-aws-emulator:<version>   # or docker rmi, or container image delete
```

Stop every instance first with `aws-emulator-stop --all`. `rm -rf ~/.aws/emulator` removes the instance files. Run it only when no instance is running. `wb remove cloud` does not uninstall the package or the image.

## Related

- [CLI tools](cli-tools.md): the AWS CLI itself.
- [Reference](reference.md): every function, setting and file.
- [Docker and Podman](https://github.com/GingerGraham/workbench-containers/blob/main/docs/engines.md): installing an engine for the container route.
