# Plugin: design

Optional design skill for the [designer](../../roles/designer/SKILL.md) and the [`front-end` specialist](../../roles/specialists/front-end.md), **off by default**.

## Activation

Enable it per project in `settings.json` ([`contracts/settings.md`](../../contracts/settings.md)), with `pm.plugins.design`:

```json
{ "design": true }
```

It is a project setting, not a per-card `Skills:` entry. The PM offers it with the designer at setup or migration when the project has a UI, and turns it on only if the user accepts. Each can be used without the other. When it is missing or `false`, the designer works from its role contract alone and the `front-end` specialist from its focus alone.

## Who reads it

- **Designer:** reads the setting and then the skill.
- **`front-end` specialist:** cannot see the project settings, so the Tech Lead names the plugin in the prompt and grants read access to this folder only, as described in the harness ([`claude-code`](../../harnesses/claude-code.md#design-plugin-and-approved-mock), [`antigravity`](../../harnesses/antigravity.md#design-plugin-and-approved-mock)).

The installers copy this folder to `~/.add-flow/plugins/design/`, and both read it from there. Nothing is installed in the target repository.

## Content

[`skills/design/SKILL.md`](skills/design/SKILL.md) says which reference to read and when: critique rubric, UX laws, UX writing, SaaS patterns, modern patterns, design direction and design contract. They do not depend on a framework or library.

## Credit

Adapted from the design skills of [brabos-ai/code-addiction](https://github.com/brabos-ai/code-addiction) at commit `8c2e8b214f2bf19223c9eb6dfa04ea0f7a477ff7`: shortened, made independent of framework and without the parts specific to that project.
