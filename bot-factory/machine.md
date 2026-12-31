# Execution machine

How the [setup](setup.md) coordinator prepares the machine that runs the coding sessions, until a real test passes. Use it **only** when the chosen provider's file in [`harnesses/`](../harnesses/) says `Needs a machine: yes`. `<harness>` below is that file, and its "Check the machine" section has what is specific to the provider. The commands are for a Bash shell.

## 1. Find the machine

Ask whether the user already has one: their own computer, a VPS or another server. Say why it is needed in one sentence, for example: "The sessions that write the code run there with nobody in front of it, and a computer that sleeps stops the work."

**WHEN** the user has none, **THEN** help them choose by the minimum, without naming a vendor:

- **System and memory:** what the requirements page named in `<harness>` says at this moment. Quote a number only with its official source and the date you read it. **WHEN** the page gives none, **THEN** say so.
- **More memory and disk:** room for the repository's own build and tests, for its dependencies and for a few worktrees at once. Take it from the project's docs, its CI or the size of an existing checkout.
- **Access:** a terminal the user can open, such as SSH, permission to install programs, and internet access to GitHub and to the provider.

Hiring, paying and creating accounts are the user's: never do it for them, and give no purchase link. Meanwhile the [execution is pending](setup.md#7-choose-who-writes-the-code) and the setup goes on.

## 2. Who runs the steps

Test your access with a harmless command, such as `id -un`.

- **WHEN** you have access, **THEN** run the steps yourself. Check everything first: reading and checking need no confirmation. Then show what is missing, with the commands and the test of section 5, and ask one confirmation before installing or changing anything. Ask again only for something that was not on that list.
- **WHEN** you have no access, **THEN** give the user, or an agent that works there, **one** step at a time, and check its output before the next.

## 3. Steps

In this order, each one checked before anything is installed:

| Step | How to check | Only when it is missing |
|---|---|---|
| Access | The harmless command answers | The user sets it up. You may give them your **public** key, and nothing else |
| System user | `id -un`: on a server, a normal user and not the administrator (`root`); on the user's own computer, the account they already use | Create a user for this work, without administrator rights |
| Git | `git --version` | Install it |
| GitHub CLI | `gh --version`, then `gh auth status` exits 0 with the account that will open the PRs | Install it; the user signs in |
| `jq` | `jq --version` | Install it: the harness reads the results with it |
| `tmux`, on Linux or macOS | `tmux -V` | Install it, for the long sessions |
| Provider's command line | Its `--version`, then the sign-in check in `<harness>` | Install it; the user signs in |
| Add Flow kit | `cat ~/.add-flow/VERSION`, and the Worker skill of this provider in [its place](../README.md#supported-providers) | The [install command](../README.md#install-user-level-optional), always with the provider named (its name is at the top of `<harness>`) |
| Checkout | `git -C <checkout> remote get-url origin \| sed 's#//[^/@]*@#//#'` is the repository | Clone it |
| Worktree folder | It exists, outside the checkout, and this user can write in it | Create it |
| Commit identity | `git -C <checkout> config user.email` ends in `@users.noreply.github.com` | Set it in this checkout only |

- Never reinstall, upgrade or change what already works, and never touch other projects or users of that machine.
- Install each tool from its own official source for that system. Look the command up; never invent one.
- **WHEN** the installed kit lacks a file this script links to, **THEN** offer the update or, when no release has that file yet, the version this script was read from (`--ref`).
- Compare `git status --porcelain` of the checkout before and after: nothing may change. **WHEN** an installer fails, **THEN** stop, show the output and do not build the files by hand.

## 4. Secrets

The user does every sign-in (GitHub, Git and the provider) directly on the machine or on the service's own page, and types any password, private key, token or sign-in code there, never in the conversation. You only check that it worked, with a command that does not print it. **WHEN** a secret shows up in the conversation, **THEN** do not use or repeat it, and tell the user to replace it. None of it goes to the settings or to the setup note.

## 5. Proof

The machine is ready only after a real coding session ran on it with nobody answering, as the user of step 3. Tell the user first that it uses a little of their plan. In one shell:

1. Prepare a temporary worktree outside the checkout. This also proves that Git can read the repository and could write to it (the push is a dry run and sends nothing), and that `gh` sees it:

```bash
CHECK="$(mktemp -d "<worktree-root>/check.XXXXXX")"
printf '%s' '{"type":"object","properties":{"answer":{"type":"string"}},"required":["answer"],"additionalProperties":false}' > "$CHECK/schema.json"
git -C <checkout> fetch origin &&
  git -C <checkout> worktree add --detach "$CHECK/wt" origin/<base-branch> &&
  git -C "$CHECK/wt" push --dry-run --no-verify origin HEAD:refs/heads/add-flow-check &&
  gh repo view <owner/repo> --json viewerPermission   # WRITE, MAINTAIN or ADMIN
```

2. Run the command in "Check the machine" of `<harness>`. It asks for a fixed answer and passes only when it prints `proof passed`: the answer and the structured result are right. The exit code of the session alone proves nothing.
3. Remove what the test created, also when it fails:

```bash
git -C <checkout> worktree remove --force "$CHECK/wt"
rm -rf "$CHECK"
```

**WHEN** any part fails, **THEN** show the error, fix it or ask, and run the proof again. Until it passes, the execution is pending and the setup is not complete.
