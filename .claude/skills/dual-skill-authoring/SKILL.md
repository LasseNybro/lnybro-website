---
name: dual-skill-authoring
description: "Create or modify any skill in this repo. Use whenever a skill is added, renamed, edited, or removed, so that it exists as both a Copilot skill and a Claude skill with identical content."
argument-hint: "Skill name and what the skill should do"
user-invocable: true
disable-model-invocation: false
---

# Dual Skill Authoring

## When to Use

Use this skill whenever a skill is created, renamed, edited, or deleted in this repository.

## Rule

Every skill must exist in both locations with identical content:

- `.github/skills/<skill-name>/SKILL.md` (Copilot)
- `.claude/skills/<skill-name>/SKILL.md` (Claude Code)

Never create or change a skill in only one location.

## Procedure

1. Choose a short kebab-case `<skill-name>` that matches the `name:` field in the frontmatter.
2. Write the skill to `.github/skills/<skill-name>/SKILL.md`.
3. Copy the same file to `.claude/skills/<skill-name>/SKILL.md`. Do not rewrite it by hand, so the two copies stay identical.
4. Verify the copies match, for example with `cmp` on both paths. Report any mismatch and fix it before finishing.
5. When editing an existing skill, apply the change to the file in `.github/skills/` and then copy it again to `.claude/skills/`. Verify again.
6. When deleting a skill, remove the folder from both locations.

## Frontmatter

- Use only fields both tools accept: `name`, `description`, `argument-hint`, `user-invocable`, `disable-model-invocation`.
- Keep `name` equal to the folder name.
- Write `description` so it states when to use the skill. Both tools use it to decide when to load the skill.

## Validation

- The skill file exists at both paths.
- Both files are byte-for-byte identical.
- The `name:` field matches the folder name in both locations.
- No skill exists in only one of the two folders.
