# 🔴 F5 BIG-IP **LTM Rewrite Profile** Terraform Module

> `terraform-bigip-ltm-profile-rewrite` manages a `bigip_ltm_profile_rewrite` and its directly-attached `bigip_ltm_profile_rewrite_uri_rules` children on a BIG-IP TMOS >= v12.1.1 device, via the `F5Networks/bigip` Terraform provider `~> 1.28`.

![Terraform](https://img.shields.io/badge/Terraform-%E2%89%A51.12.0-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/F5Networks%2Fbigip-~%3E1.28-E4002B?style=flat-square)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB?style=flat-square)
![Type](https://img.shields.io/badge/type-composite-8957E5?style=flat-square)
![Resources](https://img.shields.io/badge/resources-2-2E7D32?style=flat-square)
![Posture](https://img.shields.io/badge/posture-plan--only-000000?style=flat-square)

---

## 🧩 Overview

- 🔁 Creates one `bigip_ltm_profile_rewrite` -- the Portal Access / URI-translation rewrite engine profile -- as the module's keystone (`this`).
- 🔗 Attaches URI rewrite rules via `for_each`-keyed `bigip_ltm_profile_rewrite_uri_rules` children, keyed by each rule's own `rule_name` (the caller's map key), so adding rule #6 never re-indexes rules #1-5.
- 🍪 Renders `cookie_rules` as an **inline** `dynamic` block directly on the keystone -- unlike `uri_rules`, cookie rewrite rules are not a separate provider resource in the live schema (see SCOPE.md "Design intent").
- 🧬 Bakes in the provider's own documented defaults explicitly rather than leaving them null: `defaults_from = "/Common/rewrite"` and `cache_type = "cache-img-css-js"`, mirroring the precedent set by `terraform-bigip-ltm-profile-httpcompress` -- both values are lifted verbatim from the resource's own Argument Reference and Example Usage, not invented.
- 🔒 `ca_file`, `signing_cert`, and `signing_key` all default to `null` (the live schema marks them `optional, computed`) -- this module never fabricates a value, and `signing_key_password` is `sensitive = true`, expecting out-of-band provisioning (Terraform Cloud/Vault, or a pre-uploaded `bigip_ssl_certificate`/`bigip_ssl_key` referenced by full path).
- 🏷️ Emits `name` (full path, the practical cross-reference key), `id`, and a diagnostic `uri_rule_ids` map keyed identically to `var.uri_rules`.
- 🚫 Owns nothing downstream -- virtual servers that attach this profile live in the sibling `terraform-bigip-ltm-virtual-server` module, which consumes this module's `name` output as one entry in its own `profiles` list.

> 💡 **Why it matters:** a Portal Access deployment's rewrite profile is what keeps proxied application links, cookies, and embedded resources functional once BIG-IP sits in the middle -- it is not cosmetic configuration. Modeling URI rules as their own keyed child collection (the same pattern this catalog uses for pool members) means the rule set can grow and shrink independently of the profile's own cache/signing settings, and Terraform's implicit dependency graph guarantees the profile exists before any rule tries to attach to it.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 PARENT["terraform-bigip-ltm-profile-rewrite (parent instance, optional)"]
 THIS["terraform-bigip-ltm-profile-rewrite (this module)"]
 RES["bigip_ltm_profile_rewrite.this + bigip_ltm_profile_rewrite_uri_rules.uri_rules"]
 VS["terraform-bigip-ltm-virtual-server"]

 PARENT -->|"name, chained into defaults_from (optional, default /Common/rewrite)"| THIS
 THIS -->|"renders"| RES
 RES -->|"name consumed as a profiles[] entry"| VS

 style THIS fill:#E4002B,color:#ffffff
 style RES fill:#000000,color:#ffffff
 style PARENT fill:#ECECEC,color:#000000
 style VS fill:#ECECEC,color:#000000
```

Per SCOPE.md's Consumes table, this module requires **no** sibling-module input to apply -- `rewrite_mode`, `cache_type`, and every other scalar argument stand on their own. The one legitimate upstream wiring this catalog supports is **self-chaining**: `defaults_from` can point at another instance of this same module's `name` output to inherit from an -managed parent rewrite profile instead of the system-supplied `/Common/rewrite`. Downstream, `terraform-bigip-ltm-virtual-server` is the primary consumer, wiring this module's `name` output into its own `profiles` list (per its SCOPE.md's Consumes table: `profile_names | list(string) | terraform-bigip-ltm-profile-* family`).

---

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph Inputs["Inputs"]
 NAME["var.name"]
 MODE["var.rewrite_mode"]
 DEF["var.defaults_from"]
 BYP["var.bypass_list"]
 RWL["var.rewrite_list"]
 CACHE["var.cache_type"]
 CAF["var.ca_file"]
 CRL["var.crl_file"]
 SCERT["var.signing_cert"]
 SKEY["var.signing_key"]
 SKPW["var.signing_key_password (sensitive)"]
 SPLIT["var.split_tunneling"]
 REQ["var.request"]
 RESP["var.response"]
 COOK["var.cookie_rules, map of object"]
 URIV["var.uri_rules, map of object"]
 end

 PROFILE["bigip_ltm_profile_rewrite.this"]
 URIRULES["bigip_ltm_profile_rewrite_uri_rules.uri_rules (for_each over var.uri_rules)"]

 NAME --> PROFILE
 MODE --> PROFILE
 DEF --> PROFILE
 BYP --> PROFILE
 RWL --> PROFILE
 CACHE --> PROFILE
 CAF --> PROFILE
 CRL --> PROFILE
 SCERT --> PROFILE
 SKEY --> PROFILE
 SKPW --> PROFILE
 SPLIT --> PROFILE
 REQ -->|"dynamic request block"| PROFILE
 RESP -->|"dynamic response block"| PROFILE
 COOK -->|"dynamic cookie_rules block"| PROFILE

 PROFILE -->|"profile_name = bigip_ltm_profile_rewrite.this.name"| URIRULES
 URIV -->|"for_each"| URIRULES

 subgraph Outputs["Outputs"]
 ONAME["name"]
 OID["id"]
 OURI["uri_rule_ids, map keyed like var.uri_rules"]
 end

 PROFILE --> ONAME
 PROFILE --> OID
 URIRULES --> OURI

 style PROFILE fill:#E4002B,color:#ffffff
 style URIRULES fill:#8957E5,color:#ffffff
```

**Resource inventory** (2 resource types, keystone + `for_each` children):

| Resource | Count | Notes |
|---|---|---|
| `bigip_ltm_profile_rewrite.this` | 1 (single keystone) | The profile object itself -- rewrite mode, cache posture, Java-applet re-signing material, inline `request`/`response`/`cookie_rules` blocks. |
| `bigip_ltm_profile_rewrite_uri_rules.uri_rules` | 0..N (`for_each` over `var.uri_rules`) | One child record per map entry, keyed by the caller's own stable `rule_name` -- never `count`. |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `F5Networks/bigip` provider | `~> 1.28` (re-verify against the Registry before each new module wave) |
| Provider block | None -- the caller's root module configures `address`/`username`/`password`/`token_value` |
| BIG-IP TMOS | `>= v12.1.1` (provider floor) |

**Schema notes that bite:**

- `rewrite_mode` is a required field with no provider-side default -- SCOPE.md flags that it may not be changeable in place without recreation on some provider versions; this has not been independently confirmed against the live schema, so treat a `rewrite_mode` change as a potential destroy/recreate until proven otherwise on your target provider version.
- `defaults_from` and `cache_type` both carry explicit, non-null defaults in this module (`"/Common/rewrite"` and `"cache-img-css-js"`) precisely because the resource's own Argument Reference and both of its Example Usage blocks document those same literal values -- this module is not inventing a default where the provider leaves one unset.
- `ca_file`, `signing_cert`, and `signing_key` are marked `optional, computed` in the live schema -- this module leaves all three `null` by default so the BIG-IP device's own computed value applies rather than this module fabricating one.
- `signing_key_password` is `sensitive = true`; the provider's own Argument Reference notes that, because this value is sensitive, idempotency can fail on the update call. Source it from Terraform Cloud/Vault-managed input, never a literal in version control.
- `split_tunneling` is a **string** enum (`"true"`/`"false"` as literal strings), not a Terraform `bool` -- this module validates it as such.
- `request` and `response` are each 0-or-1-instance `set` blocks in the live schema (not repeating) -- modeled here as single nullable `object` variables rendered through a `dynamic` block with `for_each = var.x == null ? []: [var.x]`, never a `map`/`list`.
- `cookie_rules` is a **repeating** `set` block directly on `bigip_ltm_profile_rewrite` -- it is *not* the same provider resource as `bigip_ltm_profile_rewrite_uri_rules`. SCOPE.md's Discovery phase originally flagged the uri_rules-as-a-separate-resource classification as inferred from naming precedent (mirroring `bigip_ltm_pool`/`bigip_ltm_pool_attachment`); `variables.tf`'s own header notes this was subsequently verified 1:1 against the cached `terraform providers schema -json` dump for F5Networks/bigip v1.28.0 for both resources, confirming they are in fact distinct.
- `uri_rules[*].client` and `uri_rules[*].server` are each schema-enforced with `min_items = 1` -- this module models both as **required** objects (not `optional(object(...))`), matching that constraint rather than allowing an empty block that the API would reject.

---

## 🔑 Required BIG-IP User Role / Partition Access

Manager role scoped to the target partition is sufficient; Administrator is not required for this application-layer LTM object.

---

## F5 BIG-IP Prerequisites

- iControl REST enabled and reachable on the target device.
- TMOS >= v12.1.1 (provider floor).
- Target partition must already exist.
- If chaining `defaults_from` to a non-default parent, that parent rewrite profile must already exist by full path before this module runs.
- If setting `ca_file`, `signing_cert`, or `signing_key`, the referenced SSL objects must already exist on the device by full path (out of band or via `terraform-bigip-ssl-certificate`/`terraform-bigip-ssl-key`) -- this module never uploads or creates certificate/key material itself.

---

## 📁 Module Structure

| File | Role |
|---|---|
| `providers.tf` | `required_version >= 1.12.0`, pinned `F5Networks/bigip ~> 1.28` -- no `provider {}` block |
| `variables.tf` | 1:1 `bigip_ltm_profile_rewrite` argument schema plus the `uri_rules` map-of-object schema mirroring `bigip_ltm_profile_rewrite_uri_rules`'s own arguments (minus `profile_name`, supplied automatically) |
| `main.tf` | Keystone `bigip_ltm_profile_rewrite.this`; `bigip_ltm_profile_rewrite_uri_rules.uri_rules` via `for_each` over `var.uri_rules`; inline `dynamic` blocks for `request`, `response`, `cookie_rules` |
| `outputs.tf` | `name`, `id`, `uri_rule_ids` |
| `SCOPE.md` | Composite scope: in-scope/out-of-scope boundary, Consumes/Emits tables, required role, F5 prerequisites |
| `README.md` | This document |

---

## ⚙️ Quick Start

```hcl
# Caller's root module configures the provider once -- never inside this module.
# provider "bigip" {
# address = var.bigip_address
# username = var.bigip_username
# password = var.bigip_password
# }

module "app_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/app-rewrite-profile"
  rewrite_mode = "uri-translation"
}
```

---

## 🔌 Cross-Module Contract

**Consumes:**

| Input | Type | Source module |
|---|---|---|
| (none required) | -- | -- |

> ℹ️ SCOPE.md documents no required sibling-module input for this module. Two optional wiring points exist in practice: `defaults_from` may chain to another instance of this same module's `name` output (a parent rewrite profile), and `ca_file`/`signing_cert`/`signing_key` may reference full-path names from `terraform-bigip-ssl-certificate`/`terraform-bigip-ssl-key` when Java-applet re-signing is in use.

**Emits:**

| Output | Description | Consumed by |
|---|---|---|
| `name` | Full-path rewrite profile name (e.g. `/Common/my-rewrite-profile`) | `terraform-bigip-ltm-virtual-server` |
| `id` | Provider-internal id | (rarely consumed directly) |
| `uri_rule_ids` | Map of URI rewrite rule ids, keyed the same as `var.uri_rules` | (diagnostics only) |

---

## 📚 Example Library

<details><summary><strong>1 · Minimal profile, uri-translation mode</strong></summary>

The smallest real call -- the two required arguments.

```hcl
module "app_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/app-rewrite-profile"
  rewrite_mode = "uri-translation"
}
```

> ℹ️ Every other argument falls back to this module's own explicit defaults (`defaults_from = "/Common/rewrite"`, `cache_type = "cache-img-css-js"`, `crl_file = "none"`) or to `null`/`{}` where the provider itself is `optional, computed`.
</details>

<details><summary><strong>2 · Portal Access profile with bypass/rewrite URI lists</strong></summary>

```hcl
module "portal_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/portal-rewrite-profile"
  rewrite_mode = "portal"

  bypass_list  = ["https://cdn.example.com/*"]
  rewrite_list = ["https://app.example.com/*"]
}
```

> 💡 `bypass_list`/`rewrite_list` only take effect when `rewrite_mode = "portal"` -- both default to an empty list so `main.tf` never needs a null guard.
</details>

<details><summary><strong>3 · Chaining defaults_from to an -managed parent instance</strong></summary>

```hcl
module "parent_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/parent-rewrite-profile"
  rewrite_mode = "uri-translation"
}

module "child_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name          = "/Common/child-rewrite-profile"
  rewrite_mode  = "uri-translation"
  defaults_from = module.parent_rewrite_profile.name
}
```

> 🔒 This is the one legitimate upstream sibling-wiring pattern for this module -- chaining to another instance of the same module type rather than the system-supplied `/Common/rewrite` profile. Terraform's implicit dependency graph (via `module.parent_rewrite_profile.name`) orders the parent's creation first.
</details>

<details><summary><strong>4 · Cache-type override</strong></summary>

```hcl
module "no_cache_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/no-cache-rewrite-profile"
  rewrite_mode = "portal"
  cache_type   = "no-cache"
}
```

> ℹ️ `cache_type` must be one of `cache-css-js`, `cache-all`, `no-cache`, `cache-img-css-js` -- validated by this module before any HTTP call reaches the device.
</details>

<details><summary><strong>5 · Cookie rewrite rules (inline dynamic block)</strong></summary>

```hcl
module "cookie_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/cookie-rewrite-profile"
  rewrite_mode = "portal"

  cookie_rules = {
    cookie1 = {
      client_domain = "wrong.com"
      client_path   = "/this/"
      server_domain = "wrong.com"
      server_path   = "/this/"
    }
  }
}
```

> ⚠️ `cookie_rules` is **not** a separate `for_each` child resource -- it renders as an inline `dynamic "cookie_rules"` block directly on `bigip_ltm_profile_rewrite.this`, keyed by each map entry's own key (used as `rule_name`).
</details>

<details><summary><strong>6 · Single URI rewrite rule (separate child resource)</strong></summary>

```hcl
module "uri_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/uri-rewrite-profile"
  rewrite_mode = "portal"

  uri_rules = {
    tf_rule = {
      rule_type = "request"
      client = {
        host   = "www.foo.com"
        scheme = "https"
      }
      server = {
        host   = "www.bar.com"
        scheme = "https"
        path   = "/this/"
        port   = "8888"
      }
    }
  }
}
```

> 💡 Each `uri_rules` map entry renders as its own `bigip_ltm_profile_rewrite_uri_rules` resource, referencing this module's keystone by `profile_name = bigip_ltm_profile_rewrite.this.name` -- Terraform's implicit dependency graph always creates the profile first.
</details>

<details><summary><strong>7 · Multiple URI rewrite rules keyed independently</strong></summary>

```hcl
module "multi_uri_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/multi-uri-rewrite-profile"
  rewrite_mode = "portal"

  uri_rules = {
    app_rule = {
      client = { host = "app.example.com", scheme = "https" }
      server = { host = "app-internal.example.com", scheme = "https" }
    }
    static_rule = {
      rule_type = "response"
      client    = { host = "static.example.com", scheme = "https" }
      server    = { host = "static-internal.example.com", scheme = "https" }
    }
  }
}
```

> 💡 Keying on each rule's own natural name (rather than a list index) means removing `static_rule` later never forces Terraform to touch `app_rule`'s state.
</details>

<details><summary><strong>8 · Request settings -- X-Forwarded header insertion</strong></summary>

```hcl
module "xfwd_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/xfwd-rewrite-profile"
  rewrite_mode = "portal"

  request = {
    insert_xfwd_for      = "enabled"
    insert_xfwd_host     = "enabled"
    insert_xfwd_protocol = "enabled"
  }
}
```

> ℹ️ `request` is a 0-or-1-instance block -- omitted fields (`rewrite_headers` here) fall back to the provider's own computed default rather than this module fabricating a value.
</details>

<details><summary><strong>9 · Response settings -- content and header rewriting</strong></summary>

```hcl
module "response_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/response-rewrite-profile"
  rewrite_mode = "portal"

  response = {
    rewrite_content = "enabled"
    rewrite_headers = "enabled"
  }
}
```
</details>

<details><summary><strong>10 · Java-applet re-signing material from sibling SSL modules</strong></summary>

```hcl
module "applet_signing_cert" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ssl-certificate.git?ref=v1.0.0"

  #... pre-uploaded certificate material referenced out of band
}

module "applet_signing_key" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ssl-key.git?ref=v1.0.0"

  #... pre-uploaded key material referenced out of band
}

module "applet_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/applet-rewrite-profile"
  rewrite_mode = "portal"

  ca_file              = "/Common/ca-bundle.crt"
  signing_cert         = module.applet_signing_cert.name
  signing_key          = module.applet_signing_key.name
  signing_key_password = var.applet_signing_key_password # sourced from Vault/TFC-managed input
}
```

> 🔒 `signing_key_password` is `sensitive = true` and must never be a literal in version control -- source it from Terraform Cloud/Vault-managed input, matching this module suite's secrets convention. Per the org's data-handling posture, treat any certificate/key material as sensitive and confirm the source module or out-of-band process is an approved secrets path before applying.
</details>

<details><summary><strong>11 · Split tunneling for Portal Access</strong></summary>

```hcl
module "split_tunnel_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name            = "/Common/split-tunnel-rewrite-profile"
  rewrite_mode    = "portal"
  split_tunneling = "true"
}
```

> ⚠️ `split_tunneling` is a **string** (`"true"`/`"false"`), not a Terraform `bool` -- this module validates the literal string value before it ever reaches the device.
</details>

<details><summary><strong>12 · Explicit CRL bypass (no revocation list)</strong></summary>

```hcl
module "no_crl_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/no-crl-rewrite-profile"
  rewrite_mode = "portal"
  crl_file     = "none"
}
```

> ℹ️ `crl_file = "none"` is this module's own default -- shown explicitly here for clarity; it matches the provider's own Example Usage.
</details>

<details><summary><strong>13 · Multiple rewrite profiles via root-level for_each</strong></summary>

This module models exactly one rewrite profile per call, so a caller creating several wraps the module invocation itself at the root, keyed on a stable identifier -- never `count`.

```hcl
locals {
  rewrite_profiles = {
    "app-a" = { rewrite_mode = "uri-translation" }
    "app-b" = { rewrite_mode = "portal" }
  }
}

module "app_rewrite_profiles" {
  source   = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"
  for_each = local.rewrite_profiles

  name         = "/Common/${each.key}-rewrite-profile"
  rewrite_mode = each.value.rewrite_mode
}
```

> 💡 Keying on `each.key` means removing `app-b` later never forces Terraform to touch `app-a`'s state.
</details>

<details><summary><strong>14 · Renaming awareness (destroy/recreate caution)</strong></summary>

```hcl
module "app_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/app-rewrite-profile-v2" # was "/Common/app-rewrite-profile"
  rewrite_mode = "uri-translation"
}
```

> ⚠️ Full-path `name` is the object's real identity -- treat a rename as destroy/recreate. Update any virtual server still referencing the old full path (via `profiles`) in the same change, and confirm on your target provider version whether `rewrite_mode` changes are in-place or also force recreation (unconfirmed against the live schema per this module's own "Schema notes that bite").
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

Signing certificate and key feeding this rewrite profile, feeding a virtual server -- the full chain this module participates in.

```hcl
module "applet_signing_cert" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ssl-certificate.git?ref=v1.0.0"

  #... pre-uploaded certificate material referenced out of band
}

module "applet_signing_key" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ssl-key.git?ref=v1.0.0"

  #... pre-uploaded key material referenced out of band
}

module "app_rewrite_profile" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-profile-rewrite.git?ref=v1.0.0"

  name         = "/Common/app-rewrite-profile"
  rewrite_mode = "portal"

  signing_cert         = module.applet_signing_cert.name
  signing_key          = module.applet_signing_key.name
  signing_key_password = var.applet_signing_key_password

  uri_rules = {
    app_rule = {
      client = { host = "app.example.com", scheme = "https" }
      server = { host = "app-internal.example.com", scheme = "https" }
    }
  }
}

module "app_pool" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-pool.git?ref=v1.0.0"

  name     = "/Common/app-pool"
  monitors = ["/Common/http_monitor"]
  #... members
}

module "app_virtual_server" {
  source = "git::https://github.com/microsoftexpert/terraform-bigip-ltm-virtual-server.git?ref=v1.0.0"

  name        = "/Common/app-vs"
  destination = "10.0.1.100:443" # caller supplies an explicit destination, never 0.0.0.0/0
  pool_name   = module.app_pool.name
  profiles    = [module.app_rewrite_profile.name]
}
```

> 🏗️ This module's contribution to the chain is deliberately narrow: it owns exactly the rewrite profile record and its URI-rule children, nothing upstream (SSL certificate/key material, an optional parent rewrite profile) and nothing downstream (the virtual server it attaches to). Ordering matters -- signing material before the profile, the profile before the virtual server -- and Terraform's implicit dependency graph (via `module.X.name` references) enforces it automatically.
</details>

---

## 📥 Inputs

**Summary:**

| Variable | Type | Default | Required |
|---|---|---|---|
| `name` | `string` | -- | ✅ |
| `rewrite_mode` | `string` | -- | ✅ |
| `defaults_from` | `string` | `"/Common/rewrite"` | -- |
| `bypass_list` | `list(string)` | `[]` | -- |
| `rewrite_list` | `list(string)` | `[]` | -- |
| `cache_type` | `string` | `"cache-img-css-js"` | -- |
| `ca_file` | `string` | `null` | -- |
| `crl_file` | `string` | `"none"` | -- |
| `signing_cert` | `string` | `null` | -- |
| `signing_key` | `string` | `null` | -- |
| `signing_key_password` | `string` (sensitive) | `null` | -- |
| `split_tunneling` | `string` | `null` | -- |
| `request` | `object(...)` | `null` | -- |
| `response` | `object(...)` | `null` | -- |
| `cookie_rules` | `map(object(...))` | `{}` | -- |
| `uri_rules` | `map(object(...))` | `{}` | -- |

<details><summary><strong>Full <code>object</code> schemas -- <code>var.request</code>, <code>var.response</code>, <code>var.cookie_rules</code>, <code>var.uri_rules</code></strong></summary>

```hcl
variable "request" {
  type = object({
    insert_xfwd_for      = optional(string)
    insert_xfwd_host     = optional(string)
    insert_xfwd_protocol = optional(string)
    rewrite_headers      = optional(string)
  })
  default = null
}

variable "response" {
  type = object({
    rewrite_content = optional(string)
    rewrite_headers = optional(string)
  })
  default = null
}

variable "cookie_rules" {
  type = map(object({
    client_domain = string
    client_path   = string
    server_domain = string
    server_path   = string
  }))
  default = {}
}

variable "uri_rules" {
  type = map(object({
    rule_type = optional(string, "both")
    client = object({
      host   = string
      scheme = string
      path   = optional(string, "/")
      port   = optional(string, "none")
    })
    server = object({
      host   = string
      scheme = string
      path   = optional(string, "/")
      port   = optional(string, "none")
    })
  }))
  default = {}
}
```

| Field | Type | Default | Notes |
|---|---|---|---|
| `request.insert_xfwd_for` | `string` | provider computed | `"enabled"`/`"disabled"`, validated by this module. |
| `request.insert_xfwd_host` | `string` | provider computed | `"enabled"`/`"disabled"`, validated by this module. |
| `request.insert_xfwd_protocol` | `string` | provider computed | `"enabled"`/`"disabled"`, validated by this module. |
| `request.rewrite_headers` | `string` | provider computed | `"enabled"`/`"disabled"`, validated by this module. |
| `response.rewrite_content` | `string` | provider computed | `"enabled"`/`"disabled"`, validated by this module. |
| `response.rewrite_headers` | `string` | provider computed | `"enabled"`/`"disabled"`, validated by this module. |
| `cookie_rules[*].client_domain` | `string` | -- (required) | Client-side cookie domain to match. |
| `cookie_rules[*].client_path` | `string` | -- (required) | Client-side cookie path to match. |
| `cookie_rules[*].server_domain` | `string` | -- (required) | Server-side cookie domain to rewrite to. |
| `cookie_rules[*].server_path` | `string` | -- (required) | Server-side cookie path to rewrite to. |
| `uri_rules[*].rule_type` | `string` | `"both"` | `"request"`, `"response"`, or `"both"`, validated by this module. |
| `uri_rules[*].client` | `object(...)` | -- (required) | Live schema enforces `min_items = 1`; modeled as required, not optional. |
| `uri_rules[*].client.host` | `string` | -- (required) | e.g. `"www.foo.com"`. |
| `uri_rules[*].client.scheme` | `string` | -- (required) | e.g. `"https"`, `"ftp"`. |
| `uri_rules[*].client.path` | `string` | `"/"` | Must end with `/`. |
| `uri_rules[*].client.port` | `string` | `"none"` | |
| `uri_rules[*].server` | `object(...)` | -- (required) | Live schema enforces `min_items = 1`; same shape as `client`. |

</details>

---

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `name` | Full-path name of the rewrite profile (e.g. `/Common/my-rewrite-profile`) -- primary cross-reference key | No |
| `id` | Provider-internal id of the rewrite profile | No |
| `uri_rule_ids` | Map of URI rewrite rule ids, keyed like `var.uri_rules` | No |

---

## 🧠 Architecture Notes

- **URI rules are `for_each`-keyed, never `count`-indexed.** `bigip_ltm_profile_rewrite_uri_rules.uri_rules` iterates `var.uri_rules`, a `map(object(...))` keyed by each rule's own natural `rule_name` -- adding or removing one rule never touches the state of its siblings.
- **`cookie_rules` is an inline `dynamic` block, not a child resource.** Unlike `uri_rules`, cookie rewrite rules render directly onto `bigip_ltm_profile_rewrite.this` via a repeating `set` block in the live schema -- SCOPE.md's "Design intent" is explicit that the two must not be conflated in `main.tf`, and they aren't.
- **Ordering is implicit, not `depends_on`.** `bigip_ltm_profile_rewrite_uri_rules.uri_rules` references `bigip_ltm_profile_rewrite.this.name` directly for its `profile_name` argument, so Terraform's own dependency graph always creates the profile before any of its URI rules -- no explicit `depends_on` is needed or present.
- **`try(x, null)` guards every optional scalar field** (`defaults_from`, `ca_file`, `crl_file`, `signing_cert`, `signing_key`, `signing_key_password`, `split_tunneling`) in `main.tf`, so an absent value never renders a spurious empty string into the API payload.
- **`request` and `response` are single-instance, nullable objects rendered through `dynamic` blocks** with `for_each = var.x == null ? []: [var.x]` -- this is the correct pattern for a 0-or-1 `set` block in the live schema, distinct from the `map(object(...))` pattern used for genuinely repeating collections (`cookie_rules`, `uri_rules`).
- **Full-path identity is partition-specific.** `name` in the form `/Partition/name` is the practical cross-reference key `terraform-bigip-ltm-virtual-server` consumes; moving a profile between partitions is a destroy/recreate operation, not an in-place update.
- **Baked-in provider defaults are deliberate, not accidental.** `defaults_from` and `cache_type` both carry explicit non-null defaults that mirror the resource's own documented Argument Reference/Example Usage values -- this keeps `terraform plan` explicit about which parent profile and cache posture apply, rather than silently depending on provider-side computed behavior.

---

## 🧱 Design Principles

| Concern | Secure default in this module | Opt-out (caller must type extra) |
|---|---|---|
| Secrets (SSL keys/certs) | `signing_key_password` is `sensitive = true` and defaults to `null` -- never hardcoded; `ca_file`/`signing_cert`/`signing_key` reference pre-uploaded, out-of-band material by full path rather than accepting inline key/cert content | Caller supplies `signing_key_password` from a Terraform Cloud/Vault-managed input, and references real `terraform-bigip-ssl-certificate`/`terraform-bigip-ssl-key` (or out-of-band) full-path names |
| Partition scope | No implicit partition is invented -- `name` accepts the full path directly (e.g. `/Tenant-A/my-rewrite-profile`), matching the live schema's own convention (no separate computed `full_path`/`partition` attribute pair) | Caller includes the target partition segment in `name` for any non-`/Common` object |
| TLS certificate validation | Not applicable at this layer -- `signing_cert`/`signing_key`/`ca_file` govern Java-applet re-signing material for Portal Access, not the device connection's own TLS validation (that is a provider-level, caller-configured concern) | N/A |
| Monitor/health-check | Not applicable -- a rewrite profile has no health-check concept | N/A |
| Persistence / connection limits | Not applicable -- this is not a pool or virtual-server object | N/A |
| Virtual server visibility | Not applicable -- this module owns no destination/address; that is `terraform-bigip-ltm-virtual-server`'s concern | N/A |

---

## 🚀 Runbook

```powershell
cd C:\GitHubCode\newf5modules\bigip\terraform-bigip-ltm-profile-rewrite
terraform init -backend=false
terraform validate
terraform fmt -check
Remove-Item -Recurse -Force.terraform,.terraform.lock.hcl -ErrorAction SilentlyContinue
```

Pin consuming module calls to `?ref=v1.0.0` (or the current tagged release) rather than an unpinned branch reference.

---

## 🧪 Testing

This module's local proof gate is **plan-only, schema-level validation** -- `terraform init -backend=false && terraform validate && terraform fmt -check` confirm the HCL is syntactically valid, `name`/`rewrite_mode` are present (satisfying the required-field guardrails), `rewrite_mode`/`cache_type`/`split_tunneling`/`uri_rules[*].rule_type` pass this module's `validation` blocks, and the `request`/`response`/`cookie_rules`/`uri_rules` object shapes match what `main.tf` expects. It does **not** exercise real device state: it cannot confirm the target partition exists, that `defaults_from`/`ca_file`/`signing_cert`/`signing_key` resolve to real objects by full path on the device, or that the resulting rewrite behavior is correct for a given application. A human runs `terraform plan`/`apply` against an actual BIG-IP from CI, never from this authoring process.

---

## 💬 Example Output

```
module.app_rewrite_profile.bigip_ltm_profile_rewrite.this: Creating...
module.app_rewrite_profile.bigip_ltm_profile_rewrite.this: Creation complete after 1s [id=/Common/app-rewrite-profile]
module.app_rewrite_profile.bigip_ltm_profile_rewrite_uri_rules.uri_rules["app_rule"]: Creating...
module.app_rewrite_profile.bigip_ltm_profile_rewrite_uri_rules.uri_rules["app_rule"]: Creation complete after 1s [id=/Common/app-rewrite-profile-app_rule]

Outputs:

id = "/Common/app-rewrite-profile"
name = "/Common/app-rewrite-profile"
uri_rule_ids = {
 "app_rule" = "/Common/app-rewrite-profile-app_rule"
}
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `terraform validate` fails with a missing-argument error on `rewrite_mode` | `rewrite_mode` has no default in this module | Supply `rewrite_mode = "portal"` or `rewrite_mode = "uri-translation"` explicitly |
| `terraform validate` fails on `rewrite_mode`/`cache_type`/`split_tunneling` with a validation error | Value passed isn't one of the enum options this module's `validation` block enforces | Use one of the documented literal values (see Inputs table) |
| `terraform validate` fails on a `uri_rules` entry missing `client`/`server` | Both are required objects in this module (the live schema enforces `min_items = 1`) | Add both `client` and `server` blocks to every `uri_rules` map entry |
| Plan shows an unexpected destroy/recreate of one URI rule, not the whole profile | That rule's `for_each` key (its `rule_name`) changed | Expected per this module's `for_each`-on-`rule_name` design; confirm the key change was intentional |
| Plan shows a full replace of the profile after changing `rewrite_mode` | Unconfirmed against the live schema whether `rewrite_mode` is in-place updatable on your provider version | Treat as a potential destroy/recreate until verified on your target provider version; re-check the live schema before relying on an in-place update |
| `terraform apply` fails referencing `signing_cert`/`signing_key`/`ca_file` | The referenced SSL object doesn't exist at that exact full path on the target device | Confirm the sibling `terraform-bigip-ssl-certificate`/`terraform-bigip-ssl-key` module (or out-of-band upload) applied successfully first |
| `signing_key_password` shows a diff on every plan even though the value hasn't changed | The provider's own documented idempotency limitation for this sensitive field | Expected per the provider's Argument Reference; confirm the actual device-side value separately rather than relying solely on `terraform plan` |
| `connection refused` on first apply against a cloud-deployed BIG-IP | Management interface reachable only on a non-443 port (common on single-NIC AWS/Azure/GCP deployments) | Set the provider's `port` argument (env `BIGIP_PORT`) at the root module -- not a concern of this module |

---

## 🔗 Related Docs

- [`F5Networks/bigip` provider registry docs -- bigip_ltm_profile_rewrite](https://registry.terraform.io/providers/F5Networks/bigip/latest/docs/resources/ltm_profile_rewrite)
- [`F5Networks/bigip` provider registry docs -- bigip_ltm_profile_rewrite_uri_rules](https://registry.terraform.io/providers/F5Networks/bigip/latest/docs/resources/ltm_profile_rewrite_uri_rules)
- [clouddocs.f5.com -- LTM Profiles](https://clouddocs.f5.com/)
- This module's [`SCOPE.md`](./SCOPE.md)
- Sibling modules: `terraform-bigip-ltm-profile-httpcompress`, `terraform-bigip-ssl-certificate`, `terraform-bigip-ssl-key`, `terraform-bigip-ltm-virtual-server`
