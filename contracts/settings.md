# Project settings

Each project's settings live in one JSON file:

```text
~/.agent-add/projects/<project>/settings.json
```

`<project>` is `<owner>-<repo>` in lowercase, for example `brabos-ai-agent-add`. The file is validated by [`settings.schema.json`](settings.schema.json). `schema_version` is `1`. Unknown fields are rejected. Never store tokens or secrets in it.

This file is the only description of how settings are read and written, so the storage can later move to a central service without changing the roles.

## Read

At the start of each job, the PM and the Tech Lead read `settings.json` for the project. The bot profile keeps only the path of that file.

## Write

- **Onboarding** writes the file once, with the answers to the 6 preferences and the other project fields.
- **Changing a preference** changes only that field, then validates the whole file against the schema.
- **Migration:** if an existing project still has its preferences in the bot profile and has no `settings.json`, the PM writes the file once from that profile, without repeating onboarding. A saved **Tech Lead merges directly** becomes `preferences.merge: "direct"`.

Preferences are no longer copied between bot profiles.

## Fields

The schema covers the former project profile: repository data, the 6 onboarding preferences, deletions, enabled plugins, board, Tech Lead environment, stakeholder communication and commit email. `strategic` is a boolean, default `false`, and only marks a strategic project.

See [`settings.example.json`](settings.example.json) for a valid example.
