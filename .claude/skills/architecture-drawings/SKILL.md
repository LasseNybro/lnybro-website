---
name: architecture-drawings
description: "Create or update the Mermaid architecture drawings in ARCHITECTURE.md files. Use when a new project is added to the repository, and whenever a change touches infrastructure (*.tf), GitHub Actions workflows, DNS or domains, request routing, or a project's folder layout, so the existing drawings stay accurate."
argument-hint: "Project name, or the change that affects the architecture"
user-invocable: true
disable-model-invocation: false
---

# Architecture Drawings

## When to Use

Use this skill when:
- A new project is added to the repository (for example a `backend/` API).
- A change adds, removes, renames or rewires OpenTofu resources in `infrastructure/`.
- A change edits `.github/workflows/`, the state backend, secrets or deploy order.
- DNS records, custom domains, Edge Services stages or other request routing change.
- Files move between folders, so paths named in a drawing are no longer correct.

Update the drawings in the same change as the code, so they are committed together.

## Where Drawings Live

- One `ARCHITECTURE.md` per project, in the project's own folder.
- The repository root `ARCHITECTURE.md` covers the **Scaleway setup** project: the CI/CD pipeline and the OpenTofu state bucket. Its intro lists every project with a one-line description and a link to that project's `ARCHITECTURE.md`.
- `frontend/ARCHITECTURE.md` covers the **Website** project: the request path and the resources in `infrastructure/website.tf`.
- A new project gets `<project-folder>/ARCHITECTURE.md`. If the project's resources need their own OpenTofu file, name it after the project, for example `infrastructure/backend.tf`, following the `website.tf` pattern.
- `DEPLOYMENT.md` lists every `ARCHITECTURE.md` under "Repository layout". Keep that list complete.

## File Structure

Each project file uses this layout:

1. `# Architecture: <Project name>`
2. A short intro: what the project is, which files hold it, and relative links to related projects' files.
3. One `##` section per drawing. Each has one sentence saying what the drawing shows, the Mermaid block, then short bullets for facts the drawing cannot show, such as manual steps, cost limits or known pitfalls.

Typical drawings:
- **Request path**: how a user's request travels from DNS to the service that answers it.
- **Resources in `<file>.tf`**: the OpenTofu resources and their references.
- **CI/CD**: what runs on pull requests and on pushes to `main`. Only the root file has this, unless a project gets its own workflow.

## Drawing Rules

- Use Mermaid `flowchart` blocks so GitHub renders them. No image files.
- Draw only what exists in the code or was confirmed by the user. Read the `.tf` files, workflows and config before drawing; never draw planned parts as if they exist.
- Name things by their real identifiers: resource addresses, workflow file names, job names, bucket names, variable names. Shorten long resource types to `…_cache_stage.website` when the group heading makes the type clear.
- Group by where things run with `subgraph`: registrar DNS, Edge Services, Object Storage, GitHub Actions.
- In resource drawings, arrows point from a resource to the resource it depends on. Say so under the heading.
- Number the steps on request-path arrows (`1. resolve`, `2. HTTPS`).
- Show switch variables such as `enable_edge_services` in the subgraph or node label they control.
- Show things that exist but are deliberately unused or managed by hand with the muted style:
  `classDef muted fill:#f4f4f4,stroke:#bbb,color:#888,stroke-dasharray: 4 3`
- Mark resources created outside OpenTofu, such as the `lnybro-tfstates` bucket, in a bullet under the drawing.
- Use `<br/>` for line breaks inside labels, and quote labels that contain punctuation.

## Procedure: New Project

1. Confirm the project name and its folder with the user.
2. Read the project's code, its `.tf` file and any workflow changes.
3. Create `<project-folder>/ARCHITECTURE.md` with the structure above.
4. Add the project to the list in the root `ARCHITECTURE.md`, with a link.
5. If the CI/CD pipeline now builds, tests or deploys the project, update the root CI/CD drawing.
6. Add the new file to the list in `DEPLOYMENT.md`.

## Procedure: Existing Drawings

1. Find which drawings the change affects: search every `ARCHITECTURE.md` for the resource names, file names and paths the change touches.
2. Update nodes, edges, labels and bullets to match the code after the change. Remove parts that no longer exist.
3. If a resource moves between projects, move it between their files too.
4. Check the cross-links between files still point at existing paths.

## Validation

- Every node and edge matches a resource, job, file or record that exists now.
- Every project in the repository has an `ARCHITECTURE.md` and is listed in the root file and in `DEPLOYMENT.md`.
- Relative links between the files resolve.
- Each Mermaid block parses. Check it in the VS Code Markdown preview or on GitHub if unsure.
