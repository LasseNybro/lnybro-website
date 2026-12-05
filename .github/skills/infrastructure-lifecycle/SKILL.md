---
name: infrastructure-lifecycle
description: 'Use when creating or updating OpenTofu/Terraform resources, conditional infrastructure, lifecycle rules, or provider resources that may require manual console setup.'
---

# Infrastructure Lifecycle

## Preferences

- Prefer provider-native enable/disable fields and OpenTofu `lifecycle.enabled` over `count` or `for_each` for optional resource creation.
- Use `lifecycle { enabled = var.enable_resource }` when a resource should exist only while the boolean variable is true.
- Do not use `count` or `for_each` merely to hide a resource when `lifecycle.enabled` is available.
- If a provider-native field such as `mode = "disable"` or `enabled = true` is available, prefer it unless lifecycle.enabled is intended to control the resource itself.
- Use lifecycle blocks for behavior after creation: `create_before_destroy`, `prevent_destroy`, `ignore_changes`, `replace_triggered_by`, `precondition`, `postcondition`, and `enabled`.
- Keep resources in the infrastructure folder unless the resource has no provider resource or must be activated manually by the user.
- Do not remove a required resource solely to unblock deployment. Investigate the provider/API implementation, error, dependencies, provider version, and resource arguments before changing the infrastructure model.

## Conditional Resource Procedure

1. Check whether the provider resource has an enable/disable field or operation mode.
2. For OpenTofu resources controlled by project or deployment settings, prefer `lifecycle.enabled = var.enable_resource`.
3. If the provider already exposes a native enable/disable field, prefer that field when it controls provider behavior.
4. Only use `count` or `for_each` when lifecycle.enabled is unavailable or cannot express the intended dependency structure.
5. Add lifecycle rules for replacement or update behavior separately.
6. Run `tofu fmt -recursive` and `tofu validate` with a version that supports lifecycle.enabled.
7. Never remove a required resource merely to unblock deployment.

## Console-Managed Exceptions

Treat these as manual prerequisites instead of provider resources only when the provider cannot create or subscribe them:

- Billing plans and Edge Services subscriptions
- Registrar nameserver delegation
- Domain-purchase ownership and account verification

Record the manual prerequisite and add a provider resource once a supported resource implementation exists.
