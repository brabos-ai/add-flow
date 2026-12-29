# Plugin: adversarial planning review

A second look at the Intent before the PM dispatches it to the Tech Lead. It reviews planning only, never PRs. It does not replace the Worker's [reviewer subagent](../../subagents/reviewer.md).

## Enable

Enable with `pm.plugins` → `"adversarial-review": true` in settings.json. Missing or `false` means off. Bot Factory turns it on for new projects unless the stakeholder declines; this is the only exception to plugins being off by default. Migrated projects stay off until the PM turns it on with the stakeholder's ok. See [`contracts/settings.md`](../../contracts/settings.md).

## When to run

When enabled:

- If `pm.strategic` is `true`, every card goes through the reviewer.
- In other projects, every epic goes through the reviewer. Isolated deliveries normally do not, but the PM may call the reviewer when it judges it worthwhile.

Run **only one round**, during the initial analysis, after the PM writes the Intent and before dispatching to the Tech Lead. For an epic, one round covers the epic plan and its cards. Cards already covered by the epic round are not reviewed again; a card added later follows the rules above.

## Call

The PM runs the reviewer through the CLI on the project's machine (remotely, if the PM works on another machine), using `pm.adversarial_review.harness` and `pm.adversarial_review.model`.

The CLI has no board access. The request to the reviewer contains:

- these reviewer instructions;
- the full Intent content, or the epic plan and its cards;
- related context: relevant decisions, earlier cards and constraints, without secrets;
- the harness and model;
- the repository and base branch.

The response is the adjustment list below, or a failure. The same request and response can later be carried by the [Across Agents transport](../README.md#1-transport--communication); today the PM calls the CLI directly.

1. Write the request to a prompt file outside the target repository.
2. Fetch and create a detached temporary worktree outside the target checkout, for example under `tech-lead.environment.worktree_root`. Use the Intent's base branch; if that epic branch does not exist yet, use `pm.repository.base_branch`.

```
git -C <target-repo> fetch origin <base>
REVIEW="$(mktemp -d)"
git -C <target-repo> worktree add --detach "$REVIEW/wt" origin/<base>
```

3. Save the prompt as `$REVIEW/prompt.md` and run one command from `$REVIEW/wt`, using the configured harness and model.

**claude-code**

```
cd "$REVIEW/wt"
claude -p "$(cat "$REVIEW/prompt.md")" \
  --model <model> \
  --output-format json \
  --permission-mode plan \
  --tools "Read,Grep,Glob" \
  --allowedTools "Read,Grep,Glob" \
  --strict-mcp-config \
  --disable-slash-commands \
  --no-session-persistence \
  > "$REVIEW/result.json" 2> "$REVIEW/result.err"
cd <target-repo>
```

Read the review from `result` in the JSON envelope.

**antigravity**

```
cd "$REVIEW/wt"
agy -p "$(cat "$REVIEW/prompt.md")" \
  --model <model> \
  --output-format json \
  --mode plan \
  --sandbox \
  --disable-slash-commands \
  > "$REVIEW/result.json" 2> "$REVIEW/result.err"
cd <target-repo>
```

Read the review from the JSON envelope. Antigravity models must be Gemini models ([Antigravity harness](../../harnesses/antigravity.md)).

Do not use permission-bypass flags or fall back to a non-read-only command.

4. Always remove the temporary worktree and files afterwards, on success or failure:

```
git -C <target-repo> worktree remove "$REVIEW/wt"
rm -rf "$REVIEW"
```

## Reviewer instructions

You are the planning reviewer. Challenge the Intent, or the epic plan and its cards, against the repository code in your working directory. Look for gaps, vague acceptance criteria, risks and missed cases.

- Read only. Never edit files, commit, push or switch branches. Do not review PRs.
- Do not read files outside your working directory, and do not look for secrets.
- Return a short list. For each item give the **adjustment**, the **reason** (cite the code or Intent text when relevant) and the **severity**: `high`, `medium` or `low`.
- If nothing relevant is found, say **No relevant adjustments.**

## After the review

- The PM applies the adjustments that make sense to the Intent.
- The PM records what it incorporated and what it rejected, with the reason, in **one comment on the card** (for an epic, on the epic card). The card body remains the Intent ([board rules](../board/README.md#4-card-body)). If the board has no comments, add the record under the Intent's **Decisions** section in the same card body. Without a board, send the record to the stakeholder in chat.
- If an adjustment changes scope or direction, ask the stakeholder and wait for the answer before proceeding.
- Do not run a second review round.

## Failure

If the CLI or model is unavailable, or the response fails or is empty, the PM tells the stakeholder and holds the card until the stakeholder decides. Never skip the review silently. Report provider errors and Antigravity permission denials that prevented the review the same way.
