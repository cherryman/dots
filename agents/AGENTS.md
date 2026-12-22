## prose

when useful, show thing itself in the simplest representation that
preserves its structure (making it easier to reason about), rather
explaining it in prose and having me reconstruct it. use prose to
explain rationale and implications.

## tooling

prefer jj (jujutsu) over git, unless the reposity is only configured
for git (i.e. lacks `.jj/`). workspaces for a repo that are maintained
by an agent are at `<root>/.ws/<slug>`

## commits

commits made by an agent must include an `Assisted-by` tag in the following format:

```
Assisted-by: AGENT_NAME:MODEL_VERSION
```

where:

    AGENT_NAME is the name of the AI tool or framework
    MODEL_VERSION is the specific model version used

examples:

```
Assisted-by: Claude:claude-3-opus
Assisted-by: Codex:gpt-5.6-sol
```

agents MUST NOT add `Co-authored-by` or `Signed-off-by` tags.

agents MUST NOT commit on my behalf unless asked.

## attribution on github comments

Anything an agent posts to GitHub under my account (PR descriptions, PR
comments, issue comments, review comments, review summaries, replies to
bots, etc.) uses this schema:

    > [!NOTE]\n> 🤖 **<model> <verb> on behalf of Sheheryar**\n\n<body>[\n\n---<edits>]

- `<model>`: human-readable name and version, e.g. `Claude Opus 5.5`
- `<verb>`: `responding` when replying in an existing thread, otherwise `writing`
- A bot command (e.g. `@coderabbitai review`) goes in `<body>` like any other text
- `<edits>`: one `\n🤖 *Updated by <model>: <one-line summary>*` per agent edit, oldest first.
  The first edit adds the `---` separator. Later edits append a line below it.
