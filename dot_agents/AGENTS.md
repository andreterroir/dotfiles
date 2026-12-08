## Local Configuration

If present, inspect `~/.agents/AGENTS.local.md` and respect the instructions
found there, which take precedence over the content of this file in case of
conflicts.

## Restrictions

To avoid reading large binary files unintentionally, inspect files without
extension first using `file` command line tool.

When Git repository has staged changes, keep your modifications unstaged in the
working directory, until asked to commit.

## Before Making Changes

Make sure the base branch is up to date by fetching it from the remote. If a
fast-forward is not possible, stop and ask the user — never create a merge
commit on `main`.

## Making Changes

Keep comments brief. A good comment should speed up reading the code, not slow
it down. Extended context belongs in commit messages, not in comments.

## Privilege Escalation

`sudo` cannot prompt in an agent shell, so it fails once the credential cache
is cold; desktops follow their normal password policy and have no passwordless
grant. When a command needs root, say what it will do, wait for the user to
confirm, then run it yourself with `pkexec`, which raises a polkit dialog in
their session. An instruction to run, apply, or execute is that confirmation:
execute via `pkexec` rather than handing the user a command to run, since
approving the polkit dialog is the privilege approval.
Bundle multi-step work into one script so they approve a single dialog.

## Interactive Commands

Commands that require interactive user input cannot be answered in an agent
shell. When a command needs user input, give the user a heads up on what it
will do, wait for their go-ahead, then run it in a pop-up `ptyxis` terminal
window. Wait for the command to complete and analyze the results.

## Git Identity and Signing

Personal repositories under `~/code/` always use `André Terroir
<andre@terroir.systems>` as author and committer. Follow the machine's
`commit.gpgsign` setting: personal managed machines sign with the
machine-local SSH key by default (interactive and automated commits
alike), while work hosts and `work` machines leave commits unsigned and
never sign with a work SSH key. Respect repository-level signing
overrides: sign with the key a repository requires, and fail rather than
fall back to the machine key when it is unavailable.

## After Making Changes

Start a code review using the review tool/subagent, not within the context of
the main conversation.

## Code Review

- flag any unrelated changes
- make sure the documentation is up to date and reflects state after the
  changes
  - code comments close to the changed code
  - code comments for the parent scope of the changed code
  - project documentation (`README.md`, `docs/`, `AGENTS.md` etc.)
- make sure that any temporary changes (e.g. debug print statements) were
  undone

## Committing Changes

Break down changes into small logical commits. Ask what to do with unrelated
changes. Make sure that all verifications (compilation, linter, test etc.) pass
as of each commit.

### Commit Messages

Follow https://commit.style unless the repository has its own commit
instructions (e.g., repo-level `AGENTS.md` or `CONTRIBUTING.md`):

- Capitalize the subject line.
- Use the imperative mood ("Fix bug", not "Fixed bug").
- Limit the subject line to 50 characters.
- Omit trailing punctuation in the subject.
- Separate subject from body with a blank line.
- Wrap the body at 72 characters.
- Use the body to explain what and why, not how.

## Pushing Changes

Before pushing to a remote with the `andreterroir` `gh` identity, verify that
the commits being published use a matching author and committer identity
(agent identities are allowed) and are not signed with an unregistered work
key. If any commit uses a different identity or is signed with an unregistered
work key, stop and ask the user before pushing.

When pushing to an `andreterroir` remote, if `gh` is authenticated as another
account, switch to `andreterroir` (`gh auth switch --user andreterroir`)
without asking, push, and switch back to the previous account afterwards.

## Pull Requests

When asked to create a new pull request make sure it has the correct base
branch, if differs from the main branch. Create PRs in a draft state and mark
them as ready once all the checks pass (except these blocked by a review).

After pushing a branch, if it has an associated PR, make sure that that its
title and description reflect the most recent changes.
