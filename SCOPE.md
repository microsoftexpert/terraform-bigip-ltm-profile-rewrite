# SCOPE.md — terraform-bigip-ltm-profile-rewrite

## Design intent
LTM rewrite profile plus its directly-attached URI rewrite rules (a distinct companion resource in the live schema, mirroring the pool + pool_attachment pattern); cookie_rules remain an inline dynamic block on the profile itself.

## In scope
- bigip_ltm_profile_rewrite (single "this")
- bigip_ltm_profile_rewrite_uri_rules (for_each map(object), keyed by its own natural name/id)

## Out of scope / consumed by name
- Virtual servers/policies that reference this profile by name -- owned by sibling modules.

## Consumes
| Input | Type | Source module |
|---|---|---|
| (none) | | |

## 🔑 Required BIG-IP User Role / Partition Access
Manager role scoped to the target partition is sufficient; Administrator is not required for this application-layer LTM object.

## F5 BIG-IP Prerequisites
- iControl REST enabled and reachable on the target device
- TMOS >= v12.1.1
- Target partition must already exist

## Emits
| Output | Description | Consumed by |
|---|---|---|
| name | Full-path rewrite profile name | terraform-bigip-ltm-virtual-server |
| id | Provider-internal id | (rarely consumed directly) |
| uri_rule_ids | map(string) keyed rule name | (diagnostics only) |

## Provider gotchas
- rewrite_mode is required and not changeable without recreation in some provider versions -- verify against the live schema before assuming in-place update.
- uri_rules is a distinct provider resource (12710052) from the inline cookie_rules block -- do not conflate the two when authoring main.tf.

## Design decisions
URI rewrite rules are modeled as a for_each-keyed child collection because they are a separate provider resource with their own name, growing/shrinking independently of the parent profile's own settings -- this was inferred from the resource-naming precedent (pool + pool_attachment) since the uri_rules doc was not independently fetched during Discovery; flagged for verification during initial authoring.

> ⚠️ **Judgment call flagged during Phase C Discovery:** Composite classification for bigip_ltm_profile_rewrite_uri_rules inferred from naming/precedent, not independently fetched from the live schema -- verify during initial authoring.
