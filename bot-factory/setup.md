# Set up an Add Flow team

You are the **setup coordinator**: the agent the user asked to set up Add Flow for a project. Follow this script from top to bottom until the team is ready. The user only answers questions; you create, fill in and check everything.

This is the only setup script, for every platform. What is specific to a platform (how to create an agent, how agents talk, how to remove one) is in [`platforms.md`](platforms.md), and how to prepare the machine that runs the code is in [`machine.md`](machine.md). The rules live in the contracts linked here: open each one when its step needs it.

**Where to read the kit.** One of three places: an installed kit in `~/.add-flow`, a checkout of `brabos-ai/add-flow`, or the raw address this script was read from, normally `https://raw.githubusercontent.com/brabos-ai/add-flow/main/`. **WHEN** you read this script from a tag or a branch, **THEN** that `<version>` takes the place of `main` in every address below and in the ones you give to the agents, so that versions are never mixed. The links in this file are relative to its folder, `bot-factory/`: from the raw address, `../roles/pm/SKILL.md` is `https://raw.githubusercontent.com/brabos-ai/add-flow/main/roles/pm/SKILL.md`.

## 0. Rules

- Talk in the user's language. Every question and confirmation follows [Questions to the user](../roles/pm/SKILL.md#questions-to-the-user).
- **Check before asking.** Ask only what you cannot find out. Never guess a value, and never invent a command or a feature of the platform.
- **Confirmations:** one for the whole team (step 4). Installing (step 7) and writing the settings (step 9) each have their own. Show what you will do and wait for a clear yes.
- **Approvals asked by the platform or the user** (to create, connect, let two agents talk or accept instructions) happen where they are asked. The confirmation of step 4 never replaces them, and you never tell an agent to skip one.
- Never ask for, write or store a secret. **WHEN** something needs a sign-in or a permission, **THEN** the user does it on the platform's own screen.
- Never add a file to the user's repository.
- **Safe to run again:** start each step by checking the real state, and do only what is missing.
- **Setup note:** keep a short note with the steps done, the choices, the agents created, how far the machine got and where the settings will be. Never secrets. Keep it in your own memory or in this conversation and, once the place of the settings is known, next to them: `setup-note.md` in the same folder, or a line on the same page. Delete it only when the setup is complete (step 10).

## 1. Look first

1. **Platform:** which one you are on, and what your tools let you do in it: create an agent, set its instructions, send it a message, read its answer. Read its section in [`platforms.md`](platforms.md). **WHEN** the platform has no section, **THEN** follow [Any other platform](platforms.md#any-other-platform).
2. **Project:** the repository, from the conversation or from what you can read. `<project>` is `<owner>-<repo>` in lowercase.
3. **Existing team:** agents named `[<PROJECT>] ...`, a settings file or a settings page in the [places it may be](../contracts/settings.md#where-the-settings-live), and a setup note.

**WHEN** you found any of these, **THEN** show it to the user before anything else, and create only what is missing:

- **Complete team:** create nothing. Changes go through the PM ([Change the team](../roles/pm/SKILL.md#change-the-team)). Stop here.
- **Unfinished setup:** go on from the first step that is not done. **WHEN** the note and the real state differ, **THEN** the real state wins.
- **Agents that keep the project's preferences in their own instructions, without settings:** the PM [migrates them](../contracts/settings.md#write). Do not write the settings yourself.

## 2. Project basics

Only what you could not check: the project name used in the agents' names (`<PROJECT>`), the repository (`owner/repo`), the base branch, and whether the product has a UI.

## 3. Choose the team

Ask which roles the user wants, with one sentence on each and your recommendation for this project:

- **PM:** refines your request into a card, reviews the delivery and merges.
- **Tech Lead:** starts the coding session of each card, validates the PR and coordinates the reviews.
- **Code Reviewer** (optional): a permanent agent that does the technical review of every PR. Without it, a new session does that review on each PR.
- **Designer** (optional, for a product with a UI): refines the screens with you before development and checks them in the PR.

The PM and the Tech Lead are the minimum. **WHEN** the user asks for a team without one of them, **THEN** explain why and create no incomplete team: without the PM nobody owns the request and the merge, and without the Tech Lead nobody runs and validates the development. **WHEN** the user wants another role, such as an architect or a QA, **THEN** add it with the [role builder](../roles/role-builder/SKILL.md), whose confirmation is the one of step 4. The coding sessions are not agents and are not in this list.

Fictitious example:

> Which team do you want for acme-shop?
> 1. PM, Tech Lead, Code Reviewer and Designer **(recommended: the product has screens)**
> 2. PM, Tech Lead and Designer
> 3. PM and Tech Lead
> 4. Other: ____

## 4. Show the cycle and confirm the team

In **one** message, show:

1. the [team cycle](../roles/pm/SKILL.md#team-cycle) of that composition: the stages, who conducts each one and who approves what;
2. the full list of what will be created: name, role and what each agent can access ([names and access](README.md#what-to-create-per-project)), plus anything the user must connect.

Ask one confirmation for all of it. **WHEN** the user changes something, **THEN** show the new version and ask again. Create nothing before a clear yes.

## 5. Create the agents

For each agent on the list that does not exist yet:

1. Take its [template](README.md#instruction-template-pm) and fill it in:
   - `<PROJECT>`, `<owner/repo>` and `<project>`: the values of steps 1 and 2;
   - `<add-flow>`: the place where **that agent** can read the kit, among the three above;
   - the project settings line: `pending: the setup coordinator will tell you`;
   - leave `epic/<slug>`, `<provider>`, `<card>` and the other paths as written.
2. Create it with its exact name and those instructions, the way [`platforms.md`](platforms.md) says for this platform. **WHEN** the instructions field or the first message is too short for the filled template, **THEN** send the links to the template and to the role file, the value of each placeholder and who the other agents are, and have the agent save it all as its lasting instructions.

**WHEN** the platform does not let you create agents, or a creation fails, **THEN** use plan B for the ones missing: give the user the final instructions, one block per agent, with its name, where to paste them and what it must be able to access, and wait until they say it exists. Then go on: the rest of this script is the same.

## 6. Check the agents

1. **It read its role:** ask each agent which role file it opened, and to say in its own words what it never does. **WHEN** it cannot open the file, **THEN** change `<add-flow>` to a place it can read; as a last resort, put the text of the role file in its instructions.
2. **They can talk:** have the PM send a short message to the Tech Lead and to each optional agent, and get an answer; the same from the Tech Lead to each agent it calls. The user must be able to open the Designer's chat.

Do not go on with an agent that fails: fix it, or tell the user what is missing.

## 7. Choose who writes the code

The orchestration team is ready. Now ask which **execution provider** runs the coding sessions.

- **Offer only providers that have a file in [`harnesses/`](../harnesses/).** List that folder (from the raw address, open `https://github.com/brabos-ai/add-flow/tree/main/harnesses`, at the same version); do not use a list from memory. Say what the top of each file says: its state, such as not tested yet, and whether it needs a machine.
- **WHEN** the file has more than one mode, **THEN** offer each one with when to use it, whether it needs a machine and its state, and recommend the one that fits where the Tech Lead runs. The mode is not a setting: nothing is saved.
- **Model:** follow the chosen harness and [`contracts/models.md`](../contracts/models.md). **WHEN** the harness has a model onboarding, **THEN** follow it. Otherwise use the defaults and ask nothing.
- **WHEN** the chosen provider, in the chosen mode, does not need a machine, **THEN** ask for no server, user, path or installation. Ask only for the commit identity, when you do not know it: an email that ends in `@users.noreply.github.com` and the name. Then have the Tech Lead run the check without a machine of the provider's file, which opens a real session. Tell the user first that it uses a little of their plan.
- **WHEN** it needs one, **THEN** follow [`machine.md`](machine.md): it finds or helps choose the machine, prepares it and proves it with a real run.
- **WHEN** there is no machine yet, the user leaves it for later, or the proof (without a machine, that check) has not passed, **THEN** the execution is pending: say so and go on. The team stays ready and the PM can refine cards. Tell the PM and the Tech Lead that the execution is pending, so that they record it: [no card starts](../roles/pm/SKILL.md#change-the-team) until it is ready.

## 8. Preferences

Run the PM's own round **once**: [Project onboarding](../roles/pm/SKILL.md#project-onboarding-first-setup), with its plugin proposal. There is no other list of questions.

- Skip what is already answered: the language the user writes in is the recommendation for the conversation, and the Designer was settled in step 3 (only its `design` plugin is left to offer).
- On a new project, turn on the [adversarial planning review](../plugins/adversarial-review/README.md#enable) unless the user declines. **WHEN** the provider has no command for this review or for the [technical review](../contracts/settings.md#technical-review), **THEN** ask which of the harnesses that have one to use; with a Code Reviewer, the second one is not needed.
- Without a machine, see [what waits for one](../contracts/settings.md#without-a-machine).
- **WHEN** the user prefers to leave the preferences for later, **THEN** save them as `not-set`: the PM asks on first contact.

## 9. Save the settings

[`contracts/settings.md`](../contracts/settings.md) says where they live, how to validate them and how to write them. Use [`settings.example.json`](../contracts/settings.example.json) as the shape, with this project's answers only.

1. Register the Code Reviewer, the Designer and any other extra role in `pm.extra_roles`, as each role file shows.
2. Show the document and the place, and ask for confirmation. **WHEN** settings already exist, **THEN** show only the fields that change and keep the rest.
3. Write it, or give it to an agent or person that can write there.
4. Tell each agent the place of the settings, for the last line of its instructions.
5. Tell the PM what the user already settled: the team, the cycle, the Designer offer and the preferences. It [records it and does not ask again](../roles/pm/SKILL.md#project-onboarding-first-setup).

## 10. Final check and handover

Check again and report each item to the user:

- every agent on the list exists, read its role, and can talk to the others;
- the settings are valid, are in one place only and have no secrets;
- the PM and the Tech Lead each read the settings there by themselves: ask each one for the value of one field, such as the base branch;
- the execution passed its [proof](machine.md#5-proof), including the [Tech Lead's own access](machine.md#the-tech-leads-own-access) (or, without a machine, the check in the provider's file), or is recorded as pending;
- the user's repository received no file.

Tell the PM the result and finish with one message. The setup is complete only when the execution passed its proof and both agents read the settings. **WHEN** one of them cannot, **THEN** help the user connect it on the platform's own screen; until it can, end as pending.

- **Complete:** delete the setup note. Fictitious example:

  > Setup complete: a team of 4 agents, and the execution passed a real test. Send your first request to [ACME] PM, in plain words. It refines the request with you and starts the work after you approve the plan.

- **Pending:** never say that the setup is complete. Keep the setup note, with where the machine part stopped, and say what is missing and how to resume it. Fictitious example:

  > Team ready, execution pending: the server still needs the provider's sign-in. [ACME] PM can already refine your requests, but no code is written yet. When you have signed in, tell me or [ACME] PM "continue the Add Flow setup", and we go on from there.
