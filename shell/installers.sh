#!/usr/bin/env bash
# shell/installers.sh — workbench-cloud
# install-aws, install-azure, install-gcloud and their per-distro helpers.
# Ported from workbench-precursor's lazy/installers-iac.sh (the cloud-CLI
# slice — despite that file's name, these three are cloud-CLI installers,
# not IaC, per the Wave C module map §3).
#
# WORKBENCH_OS/WORKBENCH_DISTRO/WORKBENCH_ARCH are workbench-core Core API
# platform facts (contracts/core-api.md), replacing the precursor's
# DOTFILES_OS/DOTFILES_DISTRO. _download_file_robust and _wb_key_has_fingerprint
# come from workbench-core's Core API (lib/core/installers-common.sh,
# CORE_API_VERSION 1.4).
#
# install-gcloud drops the precursor's _restore_managed_shell_files call:
# that helper reset workbench-precursor's rc files to their git-committed
# state after an installer script (Google's own) tried to inject PATH/
# completion lines into them, since those rc files were live symlinks into
# a git working tree and an uncommitted diff there would block the sync
# timer. workbench-core's rc files are plain stub files written once by
# `wb install`/`wb apply` (ARCHITECTURE.md §12 D19), never a git-tracked
# working copy — the problem this workaround solved doesn't exist here.

# _cloud_brew_missing — the stop message for a macOS install
# that needs Homebrew. `wb tools install brew` comes from workbench-distro
# (workbench-core D134), so it is named only on a host that has it; anywhere
# else the message links Homebrew. workbench_tools_lookup is core's own tool
# registry lookup, and is absent when this file is sourced outside `wb tools`.
_cloud_brew_missing() {
    if command -v workbench_tools_lookup &>/dev/null && workbench_tools_lookup brew &>/dev/null; then
        log_error "brew is required on macOS. Install it with: wb tools install brew"
    else
        log_error "brew is required on macOS. Install Homebrew from https://brew.sh, then run this again."
    fi
}

# Microsoft packages.microsoft.com signing key — fetched directly from
# https://packages.microsoft.com/keys/microsoft.asc (the same host the
# installer trusts) on 2026-09-24; UID "Microsoft (Release signing)
# <gpgsecurity@microsoft.com>". Cross-check against
# https://learn.microsoft.com/en-us/linux/packages if this ever needs
# refreshing (security review M4).
_MICROSOFT_KEY_FPR="BC528686B50D79E339D3721CEB3E94ADBE1229CF"  # gitleaks:allow -- Microsoft's published repo-signing key fingerprint, public by design

_MICROSOFT_KEY_URL="https://packages.microsoft.com/keys/microsoft.asc"

# _microsoft_import_rpm_key
# Imports only the pinned Microsoft key, from a verified local copy
# (workbench-core D79 — review follow-up R1).
_microsoft_import_rpm_key() {
    _wb_rpm_import_pinned_key "${_MICROSOFT_KEY_URL}" microsoft "${_MICROSOFT_KEY_FPR}" >/dev/null
}

# ── AWS CLI install ───────────────────────────────────────────────────────────
# AWS ships the CLI v2 as a self-contained installer bundle rather than distro
# packages, so the same curl+unzip flow covers every Linux distro; only macOS
# differs (Homebrew).

# AWS CLI v2 installer signing key — copied from the AWS CLI "Installing or
# updating the latest version" documentation (Linux, "Verify the integrity
# and authenticity" section) on 2026-09-24.
# Fingerprint: FB5DB77FD5C118B80511ADA8A6310ACC4672475C. Key expires
# 2027-07-01 — AWS extends this key's expiry periodically; if verification
# starts failing with an expired-key message, refresh the block from the
# same page.
_aws_cli_public_key() {
    command cat <<'EOF'
-----BEGIN PGP PUBLIC KEY BLOCK-----

mQINBF2Cr7UBEADJZHcgusOJl7ENSyumXh85z0TRV0xJorM2B/JL0kHOyigQluUG
ZMLhENaG0bYatdrKP+3H91lvK050pXwnO/R7fB/FSTouki4ciIx5OuLlnJZIxSzx
PqGl0mkxImLNbGWoi6Lto0LYxqHN2iQtzlwTVmq9733zd3XfcXrZ3+LblHAgEt5G
TfNxEKJ8soPLyWmwDH6HWCnjZ/aIQRBTIQ05uVeEoYxSh6wOai7ss/KveoSNBbYz
gbdzoqI2Y8cgH2nbfgp3DSasaLZEdCSsIsK1u05CinE7k2qZ7KgKAUIcT/cR/grk
C6VwsnDU0OUCideXcQ8WeHutqvgZH1JgKDbznoIzeQHJD238GEu+eKhRHcz8/jeG
94zkcgJOz3KbZGYMiTh277Fvj9zzvZsbMBCedV1BTg3TqgvdX4bdkhf5cH+7NtWO
lrFj6UwAsGukBTAOxC0l/dnSmZhJ7Z1KmEWilro/gOrjtOxqRQutlIqG22TaqoPG
fYVN+en3Zwbt97kcgZDwqbuykNt64oZWc4XKCa3mprEGC3IbJTBFqglXmZ7l9ywG
EEUJYOlb2XrSuPWml39beWdKM8kzr1OjnlOm6+lpTRCBfo0wa9F8YZRhHPAkwKkX
XDeOGpWRj4ohOx0d2GWkyV5xyN14p2tQOCdOODmz80yUTgRpPVQUtOEhXQARAQAB
tCFBV1MgQ0xJIFRlYW0gPGF3cy1jbGlAYW1hem9uLmNvbT6JAlQEEwEIAD4CGwMF
CwkIBwIGFQoJCAsCBBYCAwECHgECF4AWIQT7Xbd/1cEYuAURraimMQrMRnJHXAUC
akV0ygUJDqP4lQAKCRCmMQrMRnJHXFHjD/9eyZLYcKuQOlLvtqSDtUBiEZf6ZZjM
i3ygYH8rJNtuToUH+HvSpe819urJCquXhDrlK6N+aqW0hCLtNABJG/vsafIgvIYJ
hSGgpgtNnQyMV1jViRWqPjbouw8OkYKBThUfT1i2Y+wn58ifs6ODBCmTexWtXspA
Si+Gt49xDOW0APmbOPnI+a4HJW6tVEo6MWS0WjzpiBayR3d1A4pt4YrPfSdDgpLo
h2SLQqlRqvvVZJaWBjhkErNFpfsBA06sDcPEOb0G8LBUbR4WOcdvhe5LubJbZuxC
AG9kNPCVeQP1ixwjgjXKysaxeQ6rv0VzIQgRp6tLVLWhy6AKDNvLjFSsmXZ1Wl08
Y/RlOHXlzLuQMRE6sR1wOdRxc9TsrNWTGiBK65cvSWOy03JeBkQQ8pesqltiyxI9
U21kkgiXtTSKNGfKK8pO27D81YANhRqPK7iTp6kuFiY2WtOg90KTMNlIT+Ff85Y2
b1rHj6Z0SrCkJujhWk3IBPic/wJgz01LEc/OAdUPlby90RJZcIBhSlWhT7mXnXIO
c0HWlNQrns2s3CTyYwZSiSlYe9ApeLwhjDo8NhbFuCAy61l6O5UsR4AfZxx/rGKv
2wFb1/RN/P4gNe6vmxZAPjR0AQcwD3tc2McimOLr/22kmPz8IH3I0X7WoSFr0Biz
E91G7bb0hOb/cA==
=knv7
-----END PGP PUBLIC KEY BLOCK-----
EOF
}

# _aws_verify_installer <zip> <sig>
# Verifies the detached signature against the embedded key only, using a
# throwaway keyring — the user's own keyring is never read or modified.
_aws_verify_installer() {
    local zip="$1" sig="$2" gnupg_home rc
    if ! command -v gpg &>/dev/null || ! command -v gpgv &>/dev/null; then
        log_error "gpg and gpgv are required to verify the AWS CLI installer (install the gnupg package)"
        return 1
    fi
    gnupg_home="$(mktemp -d)" || return 1
    if ! _aws_cli_public_key | gpg --homedir "${gnupg_home}" --dearmor --output "${gnupg_home}/aws.gpg" 2>/dev/null; then
        log_error "AWS CLI: failed to import the embedded signing key"
        rm -rf "${gnupg_home}"
        return 1
    fi
    gpgv --keyring "${gnupg_home}/aws.gpg" "${sig}" "${zip}" 2>/dev/null
    rc=$?
    rm -rf "${gnupg_home}"
    return ${rc}
}

# _aws_user_in_group <gid>
# Succeeds when the invoking user belongs to group <gid> (primary or
# supplementary).
_aws_user_in_group() {
    local gid="$1" user_gids
    user_gids="$(command id -G 2>/dev/null)"
    case " ${user_gids} " in
        *" ${gid} "*) return 0 ;;
    esac
    return 1
}

# _aws_safe_bin_dir <aws-path>
# Decides whether the installer may be run as root with --bin-dir set to the
# directory holding an existing `aws` (<aws-path>, from `command -v aws`).
# The installer, as root, creates and replaces a symlink in that directory,
# so a directory the user can write to would let the user redirect a root
# write. The directory is accepted only when it, and every parent up to /,
# is owned by root and not writable by the invoking user:
#   - owned by someone other than root          -> rejected
#   - writable by any user (other-write bit)    -> rejected
#   - group-writable, and the invoking user is  -> rejected
#     a member of that group
#   - group-writable, user not in that group    -> accepted (Debian's default
#     /usr/local is root:staff 2775)
# On success, prints the symlink-resolved directory (the caller passes that
# to --bin-dir, so a later swap of a path component cannot redirect the
# write). On failure, logs why and returns 1; nothing is printed.
# Uses GNU `stat -c`; only called from the Linux install path.
_aws_safe_bin_dir() {
    local aws_path="$1" dir resolved current stat_out owner group mode reason

    if [[ "${aws_path}" != /* ]]; then
        log_error "AWS CLI: 'aws' resolves to '${aws_path}', which is not a file path (a shell function or alias?) — cannot tell where to update it"
        log_error "AWS CLI: remove or rename that, or update AWS CLI manually, then re-run"
        return 1
    fi

    dir="${aws_path%/*}"
    [[ -z "${dir}" ]] && dir="/"
    if ! resolved="$(builtin cd -P -- "${dir}" 2>/dev/null && pwd -P)" || [[ -z "${resolved}" ]]; then
        log_error "AWS CLI: cannot enter '${dir}' (where 'aws' was found) to check it is safe to update"
        return 1
    fi

    current="${resolved}"
    while true; do
        if ! stat_out="$(command stat -c '%u %g %a' -- "${current}" 2>/dev/null)"; then
            log_error "AWS CLI: cannot read the ownership of '${current}'"
            return 1
        fi
        read -r owner group mode <<<"${stat_out}"

        reason=""
        if [[ "${owner}" != "0" ]]; then
            reason="owned by uid ${owner}, not root"
        elif (( (8#${mode} & 8#002) != 0 )); then
            reason="writable by any user (mode ${mode})"
        elif (( (8#${mode} & 8#020) != 0 )) && _aws_user_in_group "${group}"; then
            reason="writable by group ${group}, which you are a member of (mode ${mode})"
        fi

        if [[ -n "${reason}" ]]; then
            log_error "AWS CLI: refusing to run the installer as root against '${resolved}': '${current}' is ${reason}"
            log_error "AWS CLI: a root write into a directory you can modify could be redirected. Remove that 'aws', or update/install AWS CLI manually, then re-run"
            return 1
        fi

        [[ "${current}" == "/" ]] && break
        current="${current%/*}"
        [[ -z "${current}" ]] && current="/"
    done

    printf '%s\n' "${resolved}"
}

_aws-install-linux() {
    local arch
    case "${WORKBENCH_ARCH}" in
        x86_64|amd64)  arch="x86_64" ;;
        aarch64|arm64) arch="aarch64" ;;
        *) log_error "AWS CLI: unsupported architecture ${WORKBENCH_ARCH}"; return 1 ;;
    esac
    command -v curl &>/dev/null || { log_error "curl is required for AWS CLI installation"; return 1; }
    command -v unzip &>/dev/null || { log_error "unzip is required for AWS CLI installation"; return 1; }

    # An existing aws is updated in place, in the directory it lives in — but
    # only if that directory is safe for a root write. Checked before the
    # download so an unsafe layout fails fast.
    local bin_dir=""
    if command -v aws &>/dev/null; then
        bin_dir="$(_aws_safe_bin_dir "$(command -v aws)")" || return 1
    fi

    local tmp_dir; tmp_dir="$(mktemp -d)"
    log_info "Downloading AWS CLI installer (${arch})..."
    _download_file_robust "https://awscli.amazonaws.com/awscli-exe-linux-${arch}.zip" "${tmp_dir}/awscliv2.zip" \
        || { rm -rf "${tmp_dir}"; return 1; }
    _download_file_robust "https://awscli.amazonaws.com/awscli-exe-linux-${arch}.zip.sig" "${tmp_dir}/awscliv2.sig" \
        || { rm -rf "${tmp_dir}"; return 1; }
    # The installer runs as root — refuse anything not signed by AWS's key
    # (security review M3).
    if ! _aws_verify_installer "${tmp_dir}/awscliv2.zip" "${tmp_dir}/awscliv2.sig"; then
        log_error "AWS CLI: installer signature verification failed — refusing to run it"
        rm -rf "${tmp_dir}"
        return 1
    fi
    unzip -q "${tmp_dir}/awscliv2.zip" -d "${tmp_dir}" \
        || { log_error "AWS CLI: failed to extract installer"; rm -rf "${tmp_dir}"; return 1; }

    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || { rm -rf "${tmp_dir}"; return 1; }
    local rc=0
    if [[ -n "${bin_dir}" ]]; then
        ${elevation_cmd} "${tmp_dir}/aws/install" --update --bin-dir "${bin_dir}" || rc=1
    else
        ${elevation_cmd} "${tmp_dir}/aws/install" || rc=1
    fi
    rm -rf "${tmp_dir}"
    return "${rc}"
}

_aws-install-mac() {
    command -v brew &>/dev/null || { _cloud_brew_missing; return 1; }
    if command -v aws &>/dev/null; then brew upgrade awscli; else brew install awscli; fi
}

install-aws() {
    log_info "Installing or updating AWS CLI..."
    case "${WORKBENCH_OS}" in
        Linux) _aws-install-linux ;;
        Mac)   _aws-install-mac ;;
        *)     log_error "Unsupported OS for AWS CLI install"; return 1 ;;
    esac
    local rc=$?

    if [[ ${rc} -eq 0 ]] && command -v aws &>/dev/null; then
        log_info "AWS CLI installed: $(aws --version 2>&1 | head -1)"
    elif [[ ${rc} -ne 0 ]]; then
        log_error "AWS CLI install failed"
    else
        log_warn "aws not found on PATH after install."
    fi
    return "${rc}"
}

installed-aws() {
    command -v aws &>/dev/null
}

# ── Azure CLI install ─────────────────────────────────────────────────────────
# Microsoft publishes a vendor repo for rhel/debian/suse (packages.microsoft.com);
# Arch has no official package, so it falls back to the community AUR package
# (same yay-or-manual-makepkg pattern as workbench-security's install-1password
# arch helper), only with WORKBENCH_ALLOW_AUR=true (core D100); any
# other/unknown distro falls back further to pip, which works everywhere
# Python does. macOS uses Homebrew.
_azure-install-rhel() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1

    # Fedora ships azure-cli in its own signed repositories — prefer that
    # over a third-party repo (security review M4).
    if [[ -f /etc/fedora-release ]] && command -v dnf &>/dev/null; then
        if ${elevation_cmd} dnf install -y azure-cli; then
            return 0
        fi
        log_warn "azure-cli not available from Fedora repositories — falling back to Microsoft's repo"
    fi

    # Pinned key stored locally, repo limited to azure-cli (workbench-core
    # D79 — review follow-up R1, R2). Rewritten every run.
    _wb_dnf_vendor_repo \
        --id azure-cli \
        --name "Azure CLI" \
        --baseurl "https://packages.microsoft.com/yumrepos/azure-cli" \
        --key-url "${_MICROSOFT_KEY_URL}" \
        --fingerprint "${_MICROSOFT_KEY_FPR}" \
        --include azure-cli \
        || return 1

    if command -v dnf &>/dev/null; then
        ${elevation_cmd} dnf install -y azure-cli
    else
        ${elevation_cmd} yum install -y azure-cli
    fi
}

_azure-install-debian() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    command -v curl &>/dev/null || { log_error "curl is required"; return 1; }

    ${elevation_cmd} apt-get update
    ${elevation_cmd} apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

    # Only the pinned key is written to the keyring (D79 — follow-up R1).
    _wb_apt_keyring_pinned "${_MICROSOFT_KEY_URL}" /etc/apt/keyrings/microsoft.gpg "${_MICROSOFT_KEY_FPR}" \
        || return 1

    local az_dist
    az_dist="$(lsb_release -cs 2>/dev/null)"
    # shellcheck disable=SC1091
    [[ -z "${az_dist}" ]] && az_dist="$(. /etc/os-release 2>/dev/null && echo "${VERSION_CODENAME:-}")"
    [[ -z "${az_dist}" ]] && { log_error "azure-cli: could not determine distro codename"; return 1; }

    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/azure-cli/ ${az_dist} main" \
        | ${elevation_cmd} tee /etc/apt/sources.list.d/azure-cli.list > /dev/null

    ${elevation_cmd} apt-get update
    ${elevation_cmd} apt-get install -y azure-cli
}

_azure-install-suse() {
    local elevation_cmd; elevation_cmd="$(get-elevation-command)" || return 1
    _microsoft_import_rpm_key || return 1

    if ! zypper lr 2>/dev/null | grep -qi 'azure-cli'; then
        ${elevation_cmd} zypper addrepo --name 'Azure CLI' --check https://packages.microsoft.com/yumrepos/azure-cli azure-cli
    else
        log_info "azure-cli zypper repo already present"
    fi
    ${elevation_cmd} zypper --non-interactive refresh azure-cli
    ${elevation_cmd} zypper install -y --from azure-cli azure-cli
}

_azure-install-arch() {
    # No official Arch package — community-maintained AUR package. AUR
    # builds are opt-in (workbench-core docs/decisions-log.md D100): an AUR
    # package is an unreviewed build script, run as you, then installed as
    # root.
    if [[ "${WORKBENCH_ALLOW_AUR:-false}" != "true" ]]; then
        log_warn "Azure CLI on Arch comes only from the AUR, and AUR installs are off."
        log_warn "Install it yourself with: yay -S azure-cli"
        log_warn "Or set WORKBENCH_ALLOW_AUR=true in ~/.config/workbench/local/settings.sh and re-run 'wb tools install azure'."
        return 1
    fi
    if command -v yay &>/dev/null; then
        yay -S --noconfirm azure-cli
    else
        command -v git &>/dev/null \
            || { log_error "git is required to clone the azure-cli AUR package (or install yay)"; return 1; }
        log_info "yay not found — cloning azure-cli AUR package manually..."
        local tmp_dir; tmp_dir="$(mktemp -d)"
        git clone https://aur.archlinux.org/azure-cli.git "${tmp_dir}/azure-cli" \
            || { log_error "Failed to clone azure-cli AUR package"; rm -rf "${tmp_dir}"; return 1; }
        local rc=0
        ( builtin cd "${tmp_dir}/azure-cli" && makepkg -si --noconfirm ) || rc=1
        rm -rf "${tmp_dir}"
        return "${rc}"
    fi
}

_azure-install-pip() {
    local pip_cmd
    pip_cmd="$(command -v pip3 || command -v pip)"
    [[ -z "${pip_cmd}" ]] && { log_error "pip3 (or pip) is required to install Azure CLI without a supported distro repo"; return 1; }
    log_info "azure-cli: installing via ${pip_cmd} into the user site..."
    "${pip_cmd}" install --user --upgrade azure-cli
}

_azure-install-mac() {
    command -v brew &>/dev/null || { _cloud_brew_missing; return 1; }
    if command -v az &>/dev/null; then brew upgrade azure-cli; else brew install azure-cli; fi
}

install-azure() {
    log_info "Installing or updating Azure CLI..."

    case "${WORKBENCH_OS}" in
        Mac)
            _azure-install-mac || { log_error "Azure CLI: mac install failed"; return 1; }
            ;;
        Linux)
            # pip is only a fallback for a genuinely unrecognised distro — a
            # real failure on a known distro (repo/network issue, etc.)
            # surfaces as an error instead of silently retrying via pip and
            # risking a mixed system-package + pip install.
            case "${WORKBENCH_DISTRO}" in
                rhel)   _azure-install-rhel   || { log_error "Azure CLI: rhel install failed"; return 1; } ;;
                debian) _azure-install-debian || { log_error "Azure CLI: debian install failed"; return 1; } ;;
                suse)   _azure-install-suse   || { log_error "Azure CLI: suse install failed"; return 1; } ;;
                arch)   _azure-install-arch   || { log_error "Azure CLI: arch install failed"; return 1; } ;;
                *)
                    log_warn "Unknown distro (${WORKBENCH_DISTRO}) — falling back to pip install"
                    _azure-install-pip || return 1
                    ;;
            esac
            ;;
        *)
            log_error "Unsupported OS for Azure CLI install"; return 1
            ;;
    esac

    if command -v az &>/dev/null; then
        log_info "Azure CLI installed: $(az version --query '"azure-cli"' -o tsv 2>/dev/null || az --version 2>/dev/null | head -1)"
        echo
        echo "  Authenticate with:"
        echo "    az login"
    else
        log_warn "az not found in PATH after install. Restart your shell or check ~/.local/bin."
    fi
}

# Azure CLI's binary is az, not azure.
installed-azure() {
    command -v az &>/dev/null
}

# ── Google Cloud CLI (gcloud) install ─────────────────────────────────────────
# Google's official interactive installer is the same script on every distro
# and macOS (no vendor apt/dnf/zypper repo baked in by default), so there is
# no per-distro branching here — unlike aws/azure. Installs to
# ~/google-cloud-sdk and self-updates thereafter via `gcloud components update`.
#
# The upstream script offers, interactively, to append PATH/completion
# sourcing to shell rc files; --disable-prompts skips that entirely in a
# non-interactive run.
install-gcloud() {
    log_info "Installing or updating Google Cloud CLI (gcloud)..."

    if command -v gcloud &>/dev/null; then
        local gcloud_path; gcloud_path="$(command -v gcloud)"
        # `gcloud components update` only works for this function's own
        # ~/google-cloud-sdk install — the components manager is disabled on
        # package-manager installs (apt/dnf/brew), so it would just fail there.
        if [[ "${gcloud_path}" == "${HOME}/google-cloud-sdk/bin/gcloud" ]]; then
            log_info "gcloud found at ${gcloud_path} — updating components..."
            gcloud components update --quiet
            return $?
        fi
        log_warn "gcloud found at ${gcloud_path}, not the ~/google-cloud-sdk install this function manages."
        log_warn "It looks package-manager-installed — use that package manager (apt/dnf/brew/etc.) to update it instead."
        return 0
    fi

    command -v curl &>/dev/null || { log_error "curl is required"; return 1; }

    local tmp_script
    if ! tmp_script="$(mktemp)"; then
        log_error "Google Cloud CLI: mktemp failed — cannot create a temp file for the install script"
        return 1
    fi
    if ! _download_file_robust "https://sdk.cloud.google.com" "${tmp_script}" || [[ ! -s "${tmp_script}" ]]; then
        log_error "Google Cloud CLI: install script download failed or was empty"
        rm -f "${tmp_script}"
        return 1
    fi
    bash "${tmp_script}" --disable-prompts \
        || { log_error "Google Cloud CLI installer failed"; rm -f "${tmp_script}"; return 1; }
    rm -f "${tmp_script}"

    local sdk_bin="${HOME}/google-cloud-sdk/bin"
    [[ ":${PATH}:" != *":${sdk_bin}:"* ]] && PATH="${sdk_bin}:${PATH}"

    if command -v gcloud &>/dev/null; then
        log_info "Google Cloud CLI installed: $(gcloud --version 2>/dev/null | head -1)"
        echo
        echo "  Start a new shell to get gcloud on PATH (workbench-cloud adds"
        echo "  ~/google-cloud-sdk/bin for you)."
        echo
        echo "  Authenticate with:"
        echo "    gcloud init"
    else
        log_warn "gcloud not found on PATH after install. Check ~/google-cloud-sdk/bin."
    fi
}

installed-gcloud() {
    command -v gcloud &>/dev/null
}
