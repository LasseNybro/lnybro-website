---
name: making-project-pages
description: "Create or update personal project pages and project navigation. Use when adding a project subpage, project listing, Projects dropdown, or project status information."
argument-hint: "Project name and project description"
user-invocable: true
disable-model-invocation: false
---

# Making Project Pages

## When to Use

Use this skill when:
- Adding a new project to the Projects collection
- Creating a project detail subpage
- Updating project navigation or Projects dropdown entries
- Adding technical status or implementation information to a project

## Project Page Rules

- Keep Projects as a dedicated subpage; do not turn project entries into homepage sections or scrolling content.
- Give every project detail page a header that exactly matches the project name.
- Keep project headers concise and visually consistent.
- Do not use oversized arrows or other decorative navigation arrows on project cards.
- Make the entire project card the navigation target.
- Prefer semantic HTML tables for compact system status information.
- Remove irrelevant or vague fields from status tables. Use useful technical details such as cloud provider, region, implementation language/tool, and deployment system.
- Use the project name as the browser title only when it adds useful context; otherwise preserve the personal-site branding.

## Navigation Rules

- Projects is a main menu item and `/projects` is the collection page.
- Each project has its own subpage beneath `/projects/`.
- The Projects desktop dropdown must link directly to `/projects` and all project subpages.
- The mobile menu must include the same Projects subpages.
- About and Contact are separate subpages, not homepage scroll destinations.

## Procedure

1. Determine the project name and route, for example `/projects/scaleway`.
2. Add or update the project entry on `/projects`.
3. Create a dedicated detail subpage for `/projects/<project-slug>`.
4. Use the project name as the detail-page `<h1>`.
5. Add a short overview explaining what the project is and what it demonstrates.
6. Add technical details only when useful to an outside reader.
7. Update the desktop Projects dropdown and mobile navigation.
8. Preserve the existing blue and restrained technical visual system.
9. Build and verify the frontend after changes.

## Example Status Table

| Field | Example |
|---|---|
| Cloud Provider | Scaleway |
| Region | Amsterdam (nl-ams) |
| Language | OpenTofu / Terraform |
| Deployment | GitHub Actions |

## Validation

- Project headers exactly match project names.
- Project detail pages are reachable by direct URL.
- No project content is implemented as a homepage section.
- Desktop dropdown and mobile menu contain identical project destinations.
- Frontend builds without JSX or CSS errors.
