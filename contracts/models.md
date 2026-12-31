# Models by role

Each role runs on the model tier that fits its work. This is the only table of default models: roles and harnesses point here. Launching never asks the user and never consults a ranking.

## Tier per role

| Role | Tier | Why |
|---|---|---|
| Adversarial planning review ([`adversarial-review`](../plugins/adversarial-review/README.md)) | top | Runs once per Intent or epic, and a planning mistake spreads to the whole card |
| Technical review ([`code-review`](../roles/specialists/code-review.md)) | strong | Has to find defects, but runs on every non-trivial PR |
| `development`, `front-end` and [your own specialists](../roles/specialists/README.md#your-own-specialists) | cost-effective | Most of the tokens are spent here, including fix cycles |

The [core subagents](../subagents/README.md) use the model of the Worker that calls them. The designer, the Code Reviewer and other extra roles run in the user's bot provider, so they have no tier.

## Default model per tier

| Tier | `claude-code` | `antigravity` | `codex` |
|---|---|---|---|
| top | `opus`, effort `xhigh` | `gemini-4-neon-xhigh` | `gpt-6.3-astra`, effort `xhigh` |
| strong | `opus` | `gemini-4-neon-high` | `gpt-6.3-astra` |
| cost-effective | `opus`, effort `low` | `gemini-helium-xhigh` | `gpt-6.2-sol` |

- **No effort in the table:** do not pass one; the harness uses its own default. In Antigravity the effort is already part of the model name.
- **`claude-code`** uses aliases without a version (`opus`, `sonnet`, `fable`, `haiku`), which Claude Code resolves to the newest version.
- **`antigravity` and `codex`** have no alias without a version. The table keeps the current name of each family and is updated in each Add Flow release when a new model comes out. Antigravity uses Gemini models only.
- **`codex`** has no review command yet, so today only its cost-effective tier is used ([Codex harness](../harnesses/codex.md)).

The defaults come from [Artificial Analysis](https://artificialanalysis.ai/leaderboards/models) and its [Coding Agent Index](https://artificialanalysis.ai/agents/coding-agents) (quality, cost and time per task), read on 2026-12-30, and are reviewed in each release.

## Which model a launch uses

1. The model saved for that role in the project's [settings](settings.md#models-by-role), exactly as saved, with its saved `effort`. With no saved `effort`, pass none.
2. Otherwise, the default of the role's tier for the harness being used, with the effort in the table.

Report what was used: harness, model, effort when passed, and the tier or `pinned`. Fictitious examples:

```text
Specialist: front-end · harness claude-code · model opus, effort low (cost-effective tier)
Specialist: backend · harness codex · model gpt-6.1-terra (pinned)
```

**WHEN** the model is unavailable or refused, **THEN** hold the work and tell the PM, who decides with the user. Never switch to another model silently, and never configure an automatic fallback model.

## Pin a version or change a role's model

Only when the user asks. It becomes a project rule and stays until the user changes it:

| Role | Field | Written by |
|---|---|---|
| Adversarial planning review | `pm.adversarial_review.model` and `.effort` | PM |
| Technical review | `tech-lead.technical_review.model` and `.effort` | Tech Lead |
| A specialist that implements cards | `tech-lead.models.<specialist>.model` and `.effort` | Tech Lead |

```json
{
  "development": { "model": "claude-opus-5-6", "effort": "low" },
  "backend": { "model": "sonnet" }
}
```

To return to the default, remove the `model` and `effort` fields (or the specialist's entry). A saved model belongs to one harness: when the user changes the harness of a role, ask in the same question what to do with its saved model.

**Models saved before this table** stay valid as they are, with no migration. **WHEN** a saved model name has a version in it (a digit, such as `gemini-4-neon-high`), **THEN** the PM tells the user once that it is pinned and offers the default. Keep it unless the user accepts, and record in the PM's own project instructions that the notice was given.
