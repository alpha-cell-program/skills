# Alpha Cell skills

Claude Code skills shared across the Alpha Cell programme's machines.

A skill is a folder with a `SKILL.md` in it. Claude Code loads it when the task
matches its `description`, so the description is the whole trigger mechanism:
if it is vague, the skill never fires.

## Install

```bash
git clone https://github.com/alpha-cell-program/skills.git ~/alpha-cell-skills
~/alpha-cell-skills/install.sh
```

This symlinks each skill into `~/.claude/skills/`, where Claude Code picks it up
for every session on the machine. It never overwrites a real directory, so
Mycolab's own `mycolab-*` skills are left alone.

`./install.sh --copy` copies instead of symlinking, for anywhere symlinks are
not followed.

To update everywhere: `git pull` in the clone. Symlinked installs track it with
no further step.

## Where Claude Code looks

Two roots, both picked up:

| Path | Scope |
|---|---|
| `~/.claude/skills/<name>/SKILL.md` | every session for this user on this machine |
| `<project>/.claude/skills/<name>/SKILL.md` | that project only |

Use the project root for something genuinely specific to one codebase. Anything
reusable belongs here instead.

## Writing a skill

```markdown
---
name: my-skill
description: "What it does. Use when ... Triggers: keyword, keyword, keyword."
---

# Title

Body.
```

**Quote the `description`.** If it contains a colon followed by a space, which
any `Triggers:` list does, an unquoted YAML scalar is invalid. Claude Code's own
parser is lenient and will usually load it anyway, but a genuine parse failure
is near-silent: the skill still loads with every field dropped, falling back to
the directory name and the first line of the body, so the triggers disappear
without warning. Quote it and the problem cannot arise.

Other things worth doing:

- Put real trigger words in the description, including the ones people actually
  type. That is what decides whether the skill fires.
- Write what the thing gets wrong, not just how to call it. The install command
  is on the project's README already; the failure modes are not.
- Say what the tool cannot do. A skill that only lists capabilities sends agents
  down dead ends.
- Keep machine-specific assumptions visible. Queue names, schedulers and paths
  differ between reef-core, Berzelius and HPA Data.

## What is here

| Skill | For |
|---|---|
| `cellmap-flow` | running models over large 3D volumes with live Neuroglancer preview, or blockwise |
| `bioimage-model-zoo` | finding, testing and running models from bioimage.io |
| `huggingface` | models and datasets from the Hugging Face Hub, and cluster cache hygiene |
