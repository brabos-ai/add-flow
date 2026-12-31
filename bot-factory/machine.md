# Execution machine

How the [setup](setup.md) coordinator, or the Tech Lead when the PM [resumes the setup](../roles/pm/SKILL.md#change-the-team), prepares the machine that runs the coding sessions, until a real test passes. Use it **only** when the chosen provider's file in [`harnesses/`](../harnesses/) says `Needs a machine: yes`, or says yes for the chosen mode. `<harness>` below is that file, and its "Check the machine" section has what is specific to the provider. The commands are for a Bash shell. On Windows, that is Git Bash, which comes with [Git for Windows](https://git-scm.com/downloads/win); these steps and the proof were not tested on Windows yet, so tell the user.

## 1. Find the machine

Ask whether the user already has one: their own computer, a VPS or another server. Say why it is needed in one sentence, for example: "The sessions that write the code run there with nobody in front of it, and a computer that sleeps stops the work."

**WHEN** the user has none, **THEN** help them choose by the minimum, without naming a vendor:

- **System and memory:** what the requirements page named in `<harness>` says at this moment. Quote a number only with its official source and the date you read it. **WHEN** the page gives none, **THEN** say so.
- **More memory and disk:** room for the repository's own build and tests, for its dependencies and for a few worktrees at once. Take it from the project's docs, its CI or the size of an existing checkout.
- **Access:** a terminal the user can open, such as SSH, permission to install programs, and internet access to GitHub and to the provider.

Hiring, paying and creating accounts are the user's: never do it for them, and give no purchase link. Meanwhile the [execution is pending](setup.md#7-choose-who-writes-the-code) and the setup goes on.

## 2. Who runs the steps

Test your access with a harmless command, such as `id -un`.

- **WHEN** you have access, **THEN** run the steps yourself. Check everything first: reading and checking need no confirmation. Then show what is missing, with the commands and the test of section 5, and ask one confirmation before installing or changing anything. For a work user that does not exist yet, all of part 2 is missing: put it on the same list. Ask again only for something that was not on that list.
- **WHEN** you have no access, **THEN** give the user, or an agent that works there, **one** step at a time, and check its output before the next. Say which account runs it.

**On a server there are two accounts:**

- The **administrator account** does part 1 below, and nothing else. **WHEN** you have no access to it, **THEN** go on if everything of part 1 is already there; otherwise the user does what is missing.
- The **work user** does part 2, the proof and, later, the coding sessions. The sign-ins, the kit and the checkout must belong to it, never to the administrator, and it gets no administrator rights.
- **To reach the work user:** its own access, which the user sets up, or a switch from the administrator account (`sudo -iu <work-user>`, or `su - <work-user>` as `root`). **WHEN** this asks for a password, **THEN** the user sets up the access: never ask for the password.

**On the user's own computer there is one account**, the one they already use, and it does both parts. The user does only the installs that ask for administrator rights.

## 3. Steps

In this order, each one checked before anything is installed.

### Part 1: administrator account

| Step | How to check | Only when it is missing |
|---|---|---|
| Access | The harmless command answers | The user sets it up. You may give them your **public** key, and nothing else |
| Work user, on a server | `id -Gn <work-user>` answers and lists no administrator group (`root`, `sudo`, `wheel`, `admin`) | Create a new user without administrator rights; do not change an existing one |
| Git | `git --version` | Install it |
| GitHub CLI | `gh --version` | Install it |
| `jq` | `jq --version` | Install it: the harness reads the results with it |
| `tmux`, on Linux or macOS | `tmux -V` | Install it, for the long sessions |

### Part 2: work user

| Step | How to check | Only when it is missing |
|---|---|---|
| Switch to the work user | `id -un` prints its name | Reach it as in section 2 |
| Provider's command line | Its `--version`, then the sign-in check in `<harness>` | Install it for this user; the user signs in, in this account |
| GitHub and Git sign-in | `gh auth status` exits 0 with the account that will open the PRs, and `GIT_TERMINAL_PROMPT=0 git ls-remote <repository URL> HEAD` answers | The user signs in, in this account; `gh auth setup-git` makes Git use the same sign-in |
| Add Flow kit | `cat ~/.add-flow/VERSION`, and the Worker skill of this provider in [its place](../README.md#supported-providers) | The [install command](../README.md#install-user-level-optional), always with the provider named (its name is at the top of `<harness>`) |
| Checkout | `git -C <checkout> remote get-url origin \| sed 's#//[^/@]*@#//#'` is the repository | Clone it |
| Worktree folder | It exists, outside the checkout, and this user can write in it | Create it |
| Commit identity | In the checkout, `git config user.email` ends in `@users.noreply.github.com` and `git config user.name` is not empty | Set them in this checkout only. The name is the user's choice: ask for it |

Then the proof of section 5, still as the work user.

- Never reinstall, upgrade or change what already works, and never touch other projects or users of that machine.
- Install each tool from its own official source for that system. Look the command up; never invent one.
- **WHEN** the installed kit lacks a file this script links to, **THEN** offer the update or, when no release has that file yet, the version this script was read from (`--ref`).
- Compare `git status --porcelain` of the checkout before and after: nothing may change. **WHEN** an installer fails, **THEN** stop, show the output and do not build the files by hand.

## 4. Secrets

The user does every sign-in (GitHub, Git and the provider) directly on the machine or on the service's own page, and types any password, private key, token or sign-in code there, never in the conversation. You only check that it worked, with a command that does not print it. **WHEN** a secret shows up in the conversation, **THEN** do not use or repeat it, and tell the user to replace it. None of it goes to the settings or to the setup note.

## 5. Proof

The machine is ready only when both parts pass: a real coding session with nobody answering, and the Tech Lead's own access.

### A real session

Run it as the work user. Tell the user first that it uses a little of their plan. Use one shell; **WHEN** each of your commands starts a new one, **THEN** set the three variables again first.

1. Prepare a temporary worktree outside the checkout. This also proves that Git can read the repository, has an identity and could write to it (the push is a dry run and sends nothing), and that `gh` can write there. Use absolute paths, without `~`:

```bash
CHECKOUT="/absolute/path/of/the/checkout"
WORKTREES="/absolute/path/of/the/worktree-folder"
CHECK="$(mktemp -d "${WORKTREES:?}/add-flow-check.XXXXXX")" && echo "CHECK=$CHECK" &&
  printf '%s' '{"type":"object","properties":{"answer":{"type":"string"}},"required":["answer"],"additionalProperties":false}' > "$CHECK/schema.json" &&
  git -C "$CHECKOUT" fetch origin &&
  git -C "$CHECKOUT" worktree add --detach "$CHECK/wt" "origin/<base-branch>" &&
  git -C "$CHECK/wt" -c user.useConfigOnly=true var GIT_COMMITTER_IDENT | grep '@users\.noreply\.github\.com>' &&
  git -C "$CHECK/wt" push --dry-run --no-verify origin HEAD:refs/heads/add-flow-check &&
  gh repo view "<owner/repo>" --json viewerPermission --jq .viewerPermission | grep -E '^(WRITE|MAINTAIN|ADMIN)$' &&
  echo "prepared" | tee "$CHECK/prepared"
```

2. Run the command in "Check the machine" of `<harness>`. It does not start when step 1 did not end with `prepared`. It asks for a fixed answer and passes only when it prints `proof passed`: the answer and the structured result are right. The exit code of the session alone proves nothing.
3. Remove what the test created, also when it fails. This leaves the folder first and removes only a folder made by step 1:

```bash
cd "${CHECKOUT:?}" && case "${CHECK:?}" in
  "${WORKTREES:?}"/add-flow-check.??????)
    { [ ! -e "$CHECK/wt" ] || git worktree remove --force "$CHECK/wt"; } && rm -rf "$CHECK" && echo "removed" ;;
  *) echo "not removed, this test did not create it: $CHECK" ;;
esac
```

### The Tech Lead's own access

Another agent may run the session above, but never this check. The Tech Lead itself runs `cd <checkout> && id -un && git rev-parse --show-toplevel` on the machine and shows you the output: the work user and the checkout. **WHEN** the PM runs the planning review, its own reviews or the merge from that machine, **THEN** the PM does the same.

**WHEN** one of them cannot, **THEN** help the user connect it on the platform's own screen, and check again.

**WHEN** any part fails, **THEN** show the error, fix it or ask, and run that part again. Until both pass, the execution is pending and the setup is not complete.
