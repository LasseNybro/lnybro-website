---
name: making-pages
description: "Create or update website pages. Use for frontend page design, subpage routing, navigation structure, responsive layouts, previews, and general page implementation."
argument-hint: "Page name or page change"
user-invocable: true
disable-model-invocation: false
---

# Making Pages

## When to Use

Use this skill when:
- Creating or changing a website page
- Adding a subpage or route
- Updating page navigation
- Implementing responsive page layouts
- Previewing or validating a frontend page

## Page Workflow

- Keep menu destinations as dedicated subpages rather than homepage scrolling sections.
- Use clear, concise headings that match the page purpose.
- Preserve the site's existing visual and technical conventions.
- Ensure desktop and mobile navigation expose equivalent destinations.
- Build and verify the frontend after page changes.

## Preview Workflow

- Do not open another localhost browser page if one is already open in the editor.
- Reuse the existing preview because it updates automatically with source changes.
- Only open a browser page when no localhost preview is currently open.
- Do not create duplicate preview tabs for the same development server.

## Validation

- Direct page routes work.
- Mobile and desktop layouts remain usable.
- Navigation returns users to the correct subpage.
- The frontend builds without JSX or CSS errors.
