# Plugin: adversarial planning review

A second look at the Intent before the PM dispatches it to the Tech Lead. It reviews planning only, never PRs. PRs are reviewed by the Tech Lead's [technical review](../../roles/tech-lead/SKILL.md#technical-review). It does not replace the Worker's [reviewer subagent](../../subagents/reviewer.md).

## Enable

Enable with `pm.plugins` → `"adversarial-review": true` in settings.json. Missing or `false` means off. Initial setup turns it on for new projects unless the stakeholder declines; this is the only exception to plugins being off by default. Migrated projects stay off until the PM turns it on with the stakeholder's ok. See [`contracts/settings.md`](../../contracts/settings.md).

## Model

The review runs in the **top** tier: `pm.adversarial_review.harness` sets the harness, and the model is that harness's top-tier default in [`contracts/models.md`](../../contracts/models.md). A saved `pm.adversarial_review.model` is used instead, exactly as saved, with its saved `effort` if any. To pin a version or change the model, the user asks and the PM saves it in those fields; removing them returns to the default.

## When to run

When enabled:

- If `pm.strategic` is `true`, every card goes through the reviewer.
- In other projects, every epic goes through the reviewer. Isolated deliveries normally do not, but the PM may call the reviewer when it judges it worthwhile.

Run **only one round**, during the initial analysis, after the PM writes the Intent and before dispatching to the Tech Lead. For an epic, one round covers the epic plan and its cards. Cards already covered by the epic round are not reviewed again. A card added later to an epic also goes through the reviewer, in any project where the plugin is enabled, because it belongs to an epic: run one round on that newly added card only, before dispatching it, without reviewing the whole epic plan again.

## Call

The PM runs the reviewer through the CLI on the project's machine (remotely, if the PM works on another machine), using the harness and the model defined in [Model](#model).

The CLI has no board access. The request to the reviewer contains:

- these reviewer instructions;
- the full Intent content, or the epic plan and its cards;
- related context: relevant decisions, earlier cards and constraints, without secrets;
- the harness and model;
- the repository and base branch.

The response is the adjustment list below, or a failure. The same request and response can later be carried by the [Across Agents transport](../README.md#1-transport--communication); today the PM calls the CLI directly.

1. Check that `pm.adversarial_review` is set; if `adversarial-review` is enabled and this setting is missing, stop and treat it as a [failure](#failure). Create a temporary directory outside the target repository and save the request as `$REVIEW/prompt.md`. Keep using the same shell for all steps.
2. Fetch and create a detached temporary worktree outside the target checkout. Use the Intent's base branch; if that epic branch does not exist yet, use `pm.repository.base_branch`.

```
REVIEW="$(mktemp -d)"
# Save the request as $REVIEW/prompt.md
git -C <target-repo> fetch origin <base>
git -C <target-repo> worktree add --detach "$REVIEW/wt" origin/<base>
```

3. Run one command from `$REVIEW/wt`, using the harness and the model defined in [Model](#model):

```
MODEL="<model>"     # default: opus (claude-code), gemini-4-neon-xhigh (antigravity)
EFFORT="<effort>"   # claude-code only; default: xhigh. Leave it empty for a saved model with no saved effort
```

**claude-code**

```
cd "$REVIEW/wt"
claude -p "$(cat "$REVIEW/prompt.md")" \
  --model "$MODEL" ${EFFORT:+"--effort=$EFFORT"} \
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

The review is in the `result` field of `$REVIEW/result.json`. Treat `is_error: true` as a failure.

**antigravity**

```
cd "$REVIEW/wt"
agy -p "$(cat "$REVIEW/prompt.md")" \
  --model "$MODEL" \
  --output-format json \
  --mode plan \
  --sandbox \
  > "$REVIEW/result.json" 2> "$REVIEW/result.err"
cd <target-repo>
```

The review is in the `response` field of `$REVIEW/result.json`. Treat any `status` other than `SUCCESS` as a failure. Do not add `--disable-slash-commands`: in Antigravity 1.6.4 that flag disables `--mode plan`, and a test run then wrote a file in the temporary worktree. Antigravity has no flag that limits the session to a read-only tool list: plan mode kept a test write out of the worktree, but the CLI can still write planning files in its own session directory. Use Claude Code if you need a tool-level restriction. Antigravity models must be Gemini models ([Antigravity harness](../../harnesses/antigravity.md)).

Do not use permission-bypass flags or fall back to a non-read-only command.

4. After either harness runs, check the temporary worktree and read the result:

```
if changes="$(git -C "$REVIEW/wt" status --porcelain)" && [ -z "$changes" ]; then
  echo "worktree unchanged"
else
  echo "review failed: temporary worktree changed or could not be checked"
fi
cat "$REVIEW/result.json" "$REVIEW/result.err"
```

Any change is a [failure](#failure): do not use that review. Save the review you need, then always remove the temporary worktree and files, on success or failure:

```
cd <target-repo>
git -C <target-repo> worktree remove --force "$REVIEW/wt"
rm -rf "$REVIEW"
```

## Reviewer instructions

You are the planning reviewer. Challenge the Intent, or the epic plan and its cards, against the repository code in your working directory. Look for gaps, vague acceptance criteria, risks and missed cases.

- Read only. Never edit files, commit, push or switch branches. Do not review PRs.
- Do not read files outside your working directory, and do not look for secrets.
- Return a short list. For each item give the **adjustment**, the **reason** (cite the code or Intent text when relevant) and the **severity**: `high` or `medium`. Leave out low-severity points, such as wording and style.
- For a landing page, also check whether the message sells: the visitor's pain, the outcome they want, the differentiator and the main message are clear, specific and support the page's goal, without technical details that belong in the documentation.
- If nothing relevant is found, say **No relevant adjustments.**

## After the review

- The PM applies the adjustments that make sense to the Intent.
- The PM records the model used (for example `Adversarial review · claude-code / opus, effort xhigh (top tier)`), what it incorporated and what it rejected, with the reason, in **one comment on the card** (for an epic, on the epic card). The card body remains the Intent ([board rules](../board/README.md#4-card-body)). If the board has no comments, add the record under the Intent's **Decisions** section in the same card body. Without a board, save the record on the project's machine, outside the repository, in `~/.add-flow/projects/<project>/reviews/<YYYY-MM-DD>-<slug>.md` (`<slug>` is a short name for the card or epic), and send the stakeholder a short summary in chat (during a release, leave it for the [final message](../../roles/pm/SKILL.md#automatic-release-mode)). Never put secrets in it.
- If an adjustment changes scope or direction, ask the stakeholder and wait for the answer before proceeding.
- Do not run a second review round.

## Failure

If the plugin is enabled and `pm.adversarial_review` is missing, if the CLI or model is unavailable, if the temporary worktree changed, or if the response fails or is empty, the PM tells the stakeholder and holds the card until the stakeholder decides. Never skip the review or switch models silently. Report provider errors and Antigravity permission denials that prevented the review the same way.
