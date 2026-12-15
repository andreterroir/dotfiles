# Provisioning model

Chezmoi manages the shared configuration; machine-local overrides remain
untracked. See [AGENTS.md](../../AGENTS.md#machines) for the machine inventory
and [Commit signing](signing.md) for signing configuration and agent setup.

## Profile data

Init derives the data keys in `.chezmoi.toml.tmpl` from the machine and
persists them in `~/.config/chezmoi/chezmoi.toml`; templates and `run_*`
scripts gate on them. A config without the three profile flags or `work` fails
apply with "run chezmoi init before apply or update", and no key has a switch.

| Key | Chosen by | Selects |
| --- | --- | --- |
| `work` | the `workMachines` list in `.chezmoidata.toml` | Git identity and signing defaults, the keys a machine registers with the personal GitHub account, whether it installs Amp and deploys the Amp runner, and `nodejs-npm` and `uv` in the Fedora base set |
| `desktop` | a managed Fedora host with `gnome-shell` on `PATH` | the desktop set-up |
| `headless` | a managed Fedora host without `gnome-shell` on `PATH` | the headless set-up |
| `transient` | a non-Fedora host, a container, an Amp orb, or a hostname outside `managedHosts` | the portable set-up |

One derivation writes the three profile flags, so they exclude each other. Init
persists the data, so a change to a value or to the source needs `chezmoi init`
again; `install.sh` passes its arguments to `chezmoi apply`.

KeePassXC is installed on Linux desktops only. It keeps its own settings and
database, so `~/.config/keepassxc` stays unmanaged.

## Set-ups

A host that fits no row gets the portable set-up and nothing else: it is not
refused, and what an earlier apply left there stays.

| Set-up | Selected by | Installs | Configures | Identity and services |
| --- | --- | --- | --- | --- |
| desktop | a managed Fedora host with `gnome-shell` on `PATH` | the Fedora base CLI set (plus `nodejs-npm` and `uv` on `work`), then Ghostty, GNOME extension support, KeePassXC, Syncthing, `wl-clipboard`, OpenCode Desktop, ChatGPT Desktop (Codex), plus the Amp CLI and Amp Desktop unless `work`; Flathub Signal, Table Habit, Telegram and Zotero, plus Spotify on x86_64 | shell, Vim, tmux, Git with the LFS filter, agent instructions, the managed SSH configuration, Ghostty and its themes, topgrade, mise with claude-code and the CodeCrafters CLI, GNOME Shell extensions, the Firefox homepage policy, unattended dnf updates, GNOME Software update downloads off, Syncthing autostart | passphrase-protected machine key registered on GitHub for signing; 90-minute sudo credential timeout; Amp runner, except on a `work` machine |
| headless | a managed Fedora host without `gnome-shell` on `PATH` | the Fedora base CLI set (plus `nodejs-npm` and `uv` on `work`), the Rex server, plus the Amp CLI unless `work` | shell, Vim, tmux, Git with the LFS filter, agent instructions, the managed SSH configuration, topgrade, mise with claude-code and the CodeCrafters CLI, unattended dnf updates | passphrase-less machine key registered on GitHub for signing (except on a `work` machine), no password manager; 90-minute sudo credential timeout; personal Rex server socket; Amp runner, except on a `work` machine |
| portable | a non-Fedora host, a container, an Amp orb, or a hostname outside `managedHosts` | nothing | `~/.vimrc` with its plug snapshot, `~/.bin/git-cleanup`, the agent instructions | none: no keys, no allowlist, no runner, no sudo, no packages |

`work` changes the identity, packages, and Amp: the machine keeps its
profile's other installs, configuration, and services, creates its machine key
without registering it on GitHub, leaves Git commits unsigned (scoping `~/code/`
to `André Terroir` via `~/.gitconfig.personal` and leaving work directories to
untracked `~/.gitconfig.local`), adds `nodejs-npm` and `uv` to the Fedora base
CLI set, and skips Amp (CLI, Desktop, settings, credential helper, and
[Amp runner](#amp-runner)). `slate-vm-work` is the only one today.

## Portable set-up

A container, an Amp orb, or an unlisted host may be discarded, so it receives
only files that apply anywhere. `chezmoi init` derives the profile from the
machine; there is no flag to force it. Run `./install.sh` with `HOME` set to
the throwaway home, because the apply writes into `$HOME`; other arguments go
to `chezmoi apply`.

- Vim and its pinned plugins, `~/.bin/git-cleanup`, the agent instructions at
  `~/.agents/AGENTS.md` and `~/.config/AGENTS.md`, and the `~/cs` link wherever
  `~/Sync/cheatsheets` exists are the whole set-up. The package, sudo, and mise
  scripts render empty, and the tmux plugin script does not run.
- The host keeps its own shell, Git, and tmux configuration: `~/.bashrc`,
  `~/.bash_profile`, `~/.profile`, `~/.gitconfig`, `~/.tmux.conf`,
  `~/.gitignore`, and `~/.bin/git-editor` stay as they are. A harness that
  owns those files keeps its credential helper, hooks, and environment
  loading.
- `~/.ssh`, `~/.config/amp`, `~/.config/mise`, `~/.config/opencode`,
  `~/.config/systemd`, and `~/.config/topgrade.toml` stay unmanaged, so a
  forwarded agent and the platform's own tool settings keep working.
- Vim plugins come from their upstream repositories, so a first apply needs
  network access; the script skips when Vim is absent.
- No key, allowlist, agent unit, or runner is created, and nothing registers
  with GitHub or ampcode.com: authentication comes from the environment, such
  as a forwarded agent. This profile writes no `~/.gitconfig`, so an existing
  one keeps its own signing settings, as does an environment-provided
  configuration such as Amp's `/etc/gitconfig`; without either, commits are
  unsigned.
- Material an earlier profile left in the home is not removed: start from a
  fresh home, or delete the keys, allowlist, and agent units yourself.

`managedHosts` lists the chezmoi targets as lowercase short hostnames,
compared after stripping a `.local` suffix. Add a machine before its first
full apply, and run `chezmoi init` after changing the list. An absent list
makes every host transient.

## SSH identity

`run_once_after_10-ssh-identity.sh.tmpl` creates a missing machine key and
registers its public key with GitHub for `andreterroir`, as a signing key. A
desktop keeps its passphrase; headless keys are created without one, and an
existing encrypted key there stops the script with instructions to run
`ssh-keygen -p -f ~/.ssh/id_ed25519` and leave the new passphrase empty.

Machine keys are the identity remote servers authorize. Every managed machine
offers `~/.ssh/id_ed25519`, and a server accepts it once that public key is in
the remote account's `~/.ssh/authorized_keys`. Enrolling one is manual: this
repository does not manage `~/.ssh/authorized_keys` anywhere. Aliases and
forwarding rules belong in `~/.ssh/local_config`; a forwarded agent can hold
more keys than a server tries (six attempts by default), so pin an intended
identity there with `IdentityFile` and `IdentitiesOnly`.

A `work` machine stops after creating its key: no `gh` login, no registration,
and nothing about it reaches the personal GitHub account. `~/.gitconfig` leaves
global `[user]` and `commit.gpgsign` unset there, so commits stay unsigned and
the work key never signs commits; `~/code/` is scoped to the personal identity
via `~/.gitconfig.personal`, and work repositories are configured in untracked
`~/.gitconfig.local`. The flag stops future
registration only, so a machine marked `work` later keeps what it registered
until `gh ssh-key delete`.

Registration takes two browser confirmations: a login that grants the
`admin:ssh_signing_key` scope, and a refresh that drops it again, because
GitHub fixes a token's scopes when it issues it. Where the session has a
clipboard `gh` can write to, it copies the one-time code, so the step is a
paste; else the code is printed to retype. A run that has to register and
cannot reach GitHub, or cannot find `gh`, fails, and the next apply retries it.

## One-shot set-up scripts

The identity script above, `run_once_after_allowed-signers.sh.tmpl` (see
[Commit signing](signing.md#verification)), and `run_once_after_gh-git-protocol.sh`
are the repository's `run_once_` scripts. They run once per version of their
rendered content; the GitHub CLI script sets github.com's Git protocol to
HTTPS. Clearing their state re-runs all three:

    chezmoi state delete-bucket --bucket=scriptState
    chezmoi apply

`scriptState` records every script, but `run_onchange_` runs are keyed in
`entryState`, which this leaves alone. Use it to retry a failed run, to
recreate a deleted machine key, and to refresh `~/.allowed_signers` after a
machine registers a new signing key.

## Sudo policy

`run_onchange_before_01-sudo-timeout.sh.tmpl` installs a root-owned `0440`
rule at `/etc/sudoers.d/99-chezmoi-timestamp` before package installation on
non-transient hosts, validating a staged file with `visudo` before renaming it
into place. It raises sudo's credential timeout to 90 minutes (upstream
default 5) where password sudo stays. This repository installs no passwordless
sudo grant: cloud images or VM provisioners that want one provide their own
`/etc/sudoers.d` rule, alongside which the timeout override is a no-op.

## Packages and sources

The Fedora base CLI set includes Terra's `ghostty-terminfo`, so desktop and
headless machines accept SSH sessions with `TERM=xterm-ghostty`. This installs
the terminal description tmux needs without the Ghostty GUI. Fedora's
`ncurses-term` entry named `ghostty` does not provide `xterm-ghostty`.

Fedora takes codex, Ghostty, mise, opencode-cli, and topgrade from Terra, whose
main repository is enough: do not enable `terra-release-extras`, `-mesa`, or
`-multimedia`. Non-work Fedora desktops take Amp Desktop from Amp's own dnf
repository, installing `amp-desktop` alongside the rest of the system.
Headless machines take `rex` from Superlogical's own signed dnf repository; see [Rex server](#rex-server).
Fedora desktops also install the pinned official OpenCode
Desktop RPM for their architecture, verified against OpenCode's published
SHA-256 checksum, and bootstrap OpenAI's official ChatGPT Desktop RPM (which
includes Codex and registers OpenAI's signed dnf repository for subsequent
updates). Claude Code comes from `mise` so `topgrade` updates it alongside the
pinned runtimes and tools. The CodeCrafters CLI, which no package repository
carries, comes from `mise`'s GitHub release backend; with `cmake` and
`gcc-c++` from Fedora, a cloned CodeCrafters C project builds and submits as
is (its `project()` names no language, so CMake also wants a C++ compiler).
Chezmoi downloads the two configured Ghostty themes from a pinned upstream
revision, because Terra's Ghostty package omits bundled themes. Fedora
desktops skip Spotify on ARM, where its Flathub package is x86_64-only.

### RTL8761BU Bluetooth firmware candidate

On Fedora desktops, every apply checks for USB `2357:0604` (TP-Link UB500 V3)
and, if present, installs a candidate RTL8761BU firmware override. Checking on
every apply lets a later-connected adapter be detected; it does not watch for
hotplug. The script downloads the official [TP-Link Windows driver archive](https://static.tp-link.com/upload/driver/2025/202503/20250314/UB500_V3_Win10_Win11.zip),
checks the pinned archive and extracted firmware SHA-256 hashes, and compresses
the firmware locally with XZ CRC32. The hashes identify observed bytes, not
publisher signatures. The Windows driver is proprietary, its Linux support and
redistribution terms are uncertain, and no firmware is stored in this repo.

The override is `/usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin.xz`; the
RPM-owned stock firmware and config remain untouched. The USB check gates
installation, not firmware selection: this system-wide override also affects
any other adapter requesting `rtl8761bu_fw.bin`, even after the TP-Link is
removed. A different existing override or higher-priority firmware is not
replaced. This is an experiment: on black the kernel reported
`0xddd5c761` instead of `0xdfc6d922`, with no matching reconnect events for
about 65 minutes, but that does not establish a fix. Other causes, including
radio interference, remain possible.

After installing the override, apply reloads `btusb` immediately to try the
candidate. This disconnects **all** Bluetooth devices, so keep wired input or
other access ready before applying. A later apply that finds the candidate
already installed does not reload it again. If unloading or loading fails, the
newly installed override is removed so a later apply can retry. If loading
fails, restore the driver with `sudo modprobe btusb`. In either case, inspect
the error and kernel journal before retrying.
Check `journalctl -b -k | grep -iE 'bluetooth.*(rtl|firmware)'` for the actual
loaded version, and test mouse stability. If the expected version is not
loaded, check firmware lookup and whether the initramfs includes an older copy;
do not assume the override was selected.

To roll back and keep future applies from reinstalling the candidate, first
create `~/.config/chezmoi/disable-rtl8761bu-firmware`, then inspect and remove
only the candidate override with `sudo rm /usr/lib/firmware/updates/rtl_bt/rtl8761bu_fw.bin.xz`.
Inspect affected initramfs images with `lsinitrd` for an embedded override; if
present, rebuild those images with dracut after removing it, before rebooting.
Reinitialize the adapter when safe and check the kernel log for the stock
version. Remove the disable file and apply again to opt back in. If the adapter
is absent or the profile changes, an earlier override is left in place; remove
it explicitly if no longer wanted.

Fedora ships `start.fedoraproject.org` as the homepage default that every
Firefox update restores, so `run_onchange_firefox-homepage-policy.sh.tmpl`
installs `about:home` as a system policy in `/etc/firefox/policies/policies.json`.
No RPM owns that file, so updates leave it alone, and the setting stays
unlocked.

`dnf5-plugin-automatic` joins the Fedora base set, and
`run_onchange_after_dnf-automatic.sh.tmpl` writes `/etc/dnf/automatic.conf` with
`apply_updates = yes`, where the packaged default only downloads, and enables
`dnf5-automatic.timer`: updates install daily as a live RPM transaction, and a
kernel update takes effect at the next reboot. On desktops, it first imports
ChatGPT's bundled package-signing keys and initializes DNF's separate repository
metadata keyring, so the first unattended update needs no key approval. Both
signature checks stay enabled; a failed key import or metadata fetch fails the
apply so it can retry.

So GNOME Software does not also download updates and stage offline updates for
the next reboot,
`run_onchange_gnome-software-updates.sh.tmpl` writes a system dconf default,
`org.gnome.software download-updates = false`, into `/etc/dconf/db/local.d` and
runs `dconf update`. The user's own explicit setting still wins.

## GNOME Shell extensions

`run_onchange_set-up-gnome-shell-extensions.sh.tmpl` runs on Fedora desktops
and enables ddterm (the dropdown terminal), Window Navigator, Launch New
Instance, Night Theme Switcher, and AppIndicator support. Fedora packages all
but Night Theme Switcher, so `dnf` updates those. Night Theme Switcher comes
from extensions.gnome.org, where each build targets one shell version: it is
fetched for the running shell and reinstalled whenever the script changes,
which includes a Fedora release upgrade. Enabling writes the `org.gnome.shell`
key the Shell watches, so a fresh install takes effect at the next login.

## Syncthing

`run_onchange_install-linux-packages.sh.tmpl` installs Syncthing on Fedora
desktops, and `private_dot_config/autostart/symlink_syncthing-start.desktop`
registers the packaged launcher with XDG autostart. Devices and folders stay
unmanaged: each host keeps its own device key and a config Syncthing rewrites
at runtime, under `~/.local/state/syncthing`.

The `obsidian` device is the standard introducer: mark it as one on every
desktop, and it shares Sync, Documents, and notes. An introducer adds a device
only to folders it already shares with the receiver and never creates folders,
so accept its folder offers in the new machine's GUI; a folder created by hand
gets a new folder ID that never syncs. `archive` is outside obsidian's
folders: share it from x1 or black, and accept that offer too.

`symlink_cs.tmpl` links `~/cs` to `~/Sync/cheatsheets` on any machine where
that folder exists, and creates nothing where it does not.

## tmux plugins

`.chezmoitemplates/tmux-plugins` holds the plugin list that
`dot_tmux.conf.tmpl` includes, and `run_onchange_after_tmux-plugins.sh.tmpl`
checksums it, so adding a plugin re-runs the installer. The script installs
TPM when it is missing, then clones whatever `@plugin` lines are missing. A
server started before TPM loaded has no `TMUX_PLUGIN_MANAGER_PATH`, which the
installer needs, so the script sets it, and it stops a server it started,
so no stray server is left behind.

## Amp runner

`run_onchange_after_amp-runner.sh.tmpl` enables the systemd user unit
`~/.config/systemd/user/amp-runner.service` on every machine with a desktop or
headless profile, except a `work` machine. It runs `amp --no-tui` from
`~/code`, names the runner after the hostname, serves `~/code/dotfiles` and
discovers the other checkouts beneath `~/code`, so threads can be created on
the machine from ampcode.com. Linger keeps it up without a login, and the unit
puts `~/.profile`'s user directories on `PATH`, because a thread inherits
the service's environment rather than a login shell's.

A `work` machine is gated rather than torn down: chezmoi stops deploying the
unit and the script, but a machine that already ran a runner keeps it, and its
linger, until `systemctl --user disable --now amp-runner.service` runs there;
keep linger on a headless machine, which the [Rex server](#rex-server) needs
too. Dropping a machine from `workMachines` restores the unit but does not
re-run the script, so enable it by hand.

Enabling is the script's work: it writes the unit's `default.target.wants`
link and turns linger on, so the runner starts with the next boot or login. No
apply step starts or restarts it, as
[AGENTS.md](../../AGENTS.md#apply-writes-configuration) requires. A run that
exits early, because `amp` is missing or no user manager answers, counts as
done, so enable the runner by hand once the precondition holds. The runner
updates itself, installing new releases and restarting into them once no
thread is running, at most once every 12 hours.

`--remote-control-portals` gives every thread on the runner a Portal tab for
the dev servers and pages it starts. A runner's portals are not public and
have no review button; this runner is not shared, so only the Amp account opens
them, and the Amp apps' **Allow Portals** switches stay manual.

Running the runner on every non-transient machine is deliberate, so threads
reach every machine from ampcode.com. The cost is that whoever controls that
Amp account can run code there, including as root where passwordless sudo is
present; share a runner workspace only with people trusted on the machine.

`private_dot_config/private_amp/modify_settings.json` enables
`amp.runner.env.enabled`, so runner threads get the Secrets & Env Vars
configured on ampcode.com, as orb threads do. The script merges the managed
keys into the file the CLI owns: it writes that file when it is empty, and
needs `jq` to merge an existing one, so a first apply that runs before the
package script installs `jq` leaves a non-empty file alone and the next apply
merges it. Every thread on the runner can read those variables,
including threads created remotely; a runner shared with `--share` injects
only the workspace and project values.

## Rex server

Rex for Linux ships only the server and CLI, so only headless machines, work
ones included, get it, as hosts that the Mac and iPhone apps reach. The
package script writes `/etc/yum.repos.d/rex.repo` the way Rex's install script
does, on the `stable` channel, and installs `rex`. Fedora's own `Rex` package
is (R)?ex, an unrelated Perl tool that also owns `/usr/bin/rex`, so the
package script stops with a message while it is installed; remove it and
apply again.

`run_onchange_after_rex-server.sh` enables the packaged user unit `rex.socket`
and turns linger on, which is what `rex server install` does, without starting
anything: the socket listens from the next boot, and the first `rex` command,
local or over SSH, starts `rex.service`. Until then any `rex` command starts a
short-lived server of its own. A run that exits early, because `rex` is missing
or no user manager answers, counts as done, so enable the socket by hand with
`systemctl --user enable rex.socket` once the precondition holds.

A package upgrade never restarts the server, because a restart ends every
session; restart `rex.service` when convenient to run the new version.
`~/.config/rex/init.lua` stays unmanaged until there is something to change.
