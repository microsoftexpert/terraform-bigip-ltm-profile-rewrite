# variables.tf -- terraform-bigip-ltm-profile-rewrite
#
# Scope (see SCOPE.md): this module owns bigip_ltm_profile_rewrite ("this") and its directly
# owned bigip_ltm_profile_rewrite_uri_rules children (for_each, keyed by each rule's own
# rule_name). cookie_rules are NOT a separate provider resource -- they are an inline "set"
# block on bigip_ltm_profile_rewrite itself, so they are modeled here as a map(object(...))
# rendered via a dynamic block in main.tf, not as a second for_each child resource.
#
# Schema verified 1:1 against the cached "terraform providers schema -json" dump for
# F5Networks/bigip v1.28.0 (bigip_ltm_profile_rewrite, bigip_ltm_profile_rewrite_uri_rules) and
# cross-checked against the rendered Argument Reference at
# https://raw.githubusercontent.com/F5Networks/terraform-provider-bigip/master/docs/resources/
# bigip_ltm_profile_rewrite.md and bigip_ltm_profile_rewrite_uri_rules.md.
#
# Full-path note: the live v1.28.0 schema for bigip_ltm_profile_rewrite exposes neither a
# computed `full_path` attribute nor a non-computed `partition` attribute (unlike
# bigip_ltm_ifile, which genuinely splits name/partition/sub_path/full_path) -- so this module
# does NOT add a `partition` variable. `name` accepts the full path directly (e.g.
# "/Common/my-rewrite-profile"), per the provider's own Argument Reference ("name should be in
# full path which is combination of partition and profile name") and its Example Usage, which
# never sets a separate `partition` argument. This matches the catalog-wide convention used by
# bigip_ltm_pool / bigip_ltm_snat.

variable "name" {
 description = <<-EOT
 Full-path name of the BIG-IP LTM rewrite profile -- the combination of partition + name
 (e.g. "/Common/my-rewrite-profile") or partition + directory + name. BIG-IP addresses this
 profile by full path; it is the resource's real, practical primary key, not an opaque
 provider id. Required by the live schema.
 EOT
 type = string
}

variable "rewrite_mode" {
 description = <<-EOT
 Required. Specifies the type of rewrite operation the profile performs. Possible values:
 "portal", "uri-translation". No provider-side default -- the caller must choose explicitly.
 EOT
 type = string

 validation {
 condition = contains(["portal", "uri-translation"], var.rewrite_mode)
 error_message = "rewrite_mode must be one of: portal, uri-translation."
 }
}

variable "defaults_from" {
 description = <<-EOT
 Full-path name of the parent profile this profile inherits settings from. Not marked
 `computed` in the live provider schema, but the resource's own Argument Reference documents
 "The default is the system-supplied `rewrite` profile", and both of the resource's own
 Example Usage blocks explicitly set this to "/Common/rewrite" -- this module bakes that same
 value in explicitly (rather than leaving it null) to keep plans explicit about which parent
 profile is inherited from, mirroring the precedent set by terraform-bigip-ltm-profile-httpcompress.
 Set to another instance of this same module's `name` output to chain from an -managed
 parent rewrite profile instead.
 EOT
 type = string
 default = "/Common/rewrite"
}

variable "bypass_list" {
 description = <<-EOT
 Optional. List of URIs to bypass inside a web page when the page is accessed using Portal
 Access (rewrite_mode = "portal"). Defaults to an empty list so main.tf never needs a null
 guard before passing it to the provider.
 EOT
 type = list(string)
 default = []
}

variable "rewrite_list" {
 description = <<-EOT
 Optional. List of URIs to rewrite inside a web page when the page is accessed using Portal
 Access (rewrite_mode = "portal"). Defaults to an empty list so main.tf never needs a null
 guard before passing it to the provider.
 EOT
 type = list(string)
 default = []
}

variable "cache_type" {
 description = <<-EOT
 Optional. Specifies the type of client caching. Possible values: "cache-css-js",
 "cache-all", "no-cache", "cache-img-css-js". Provider-documented default:
 "cache-img-css-js" -- baked in here explicitly (not left null) since the resource's own
 Argument Reference and Example Usage both document this literal default value.
 EOT
 type = string
 default = "cache-img-css-js"

 validation {
 condition = contains(["cache-css-js", "cache-all", "no-cache", "cache-img-css-js"], var.cache_type)
 error_message = "cache_type must be one of: cache-css-js, cache-all, no-cache, cache-img-css-js."
 }
}

variable "ca_file" {
 description = <<-EOT
 Optional. Full-path name of a CA certificate against which to verify signed Java applet
 signatures (e.g. "/Common/ca-bundle.crt"). Marked `optional, computed` in the live provider
 schema -- null (the default) lets the BIG-IP device apply/report its own computed value
 rather than this module fabricating one.
 EOT
 type = string
 default = null
}

variable "crl_file" {
 description = <<-EOT
 Optional. Full-path name of a CRL against which to verify signed Java applet signature
 certificates. Provider-documented default: "none" -- baked in here explicitly, matching the
 resource's own Example Usage (crl_file = "none").
 EOT
 type = string
 default = "none"
}

variable "signing_cert" {
 description = <<-EOT
 Optional. Full-path name of a certificate used for re-signing signed Java applets after
 patching (e.g. "/Common/default.crt"). Marked `optional, computed` in the live provider
 schema -- null (the default) lets the BIG-IP device apply/report its own computed value
 rather than this module fabricating one.
 EOT
 type = string
 default = null
}

variable "signing_key" {
 description = <<-EOT
 Optional. Full-path name of a key used for re-signing signed Java applets after patching
 (e.g. "/Common/default.key"). Marked `optional, computed` in the live provider schema --
 null (the default) lets the BIG-IP device apply/report its own computed value rather than
 this module fabricating one.
 EOT
 type = string
 default = null
}

variable "signing_key_password" {
 description = <<-EOT
 Optional. Pass phrase used to encrypt the private signing key referenced by `signing_key`.
 Sensitive -- per this module suite's secure-by-default convention, secret-shaped fields are never
 hardcoded and are marked `sensitive = true`. The provider's own Argument Reference notes
 that, because this value is sensitive, idempotency can fail on the update call -- source it
 from Terraform Cloud/Vault-managed input, never a literal in version control. null = not
 set (the provider marks this `optional, computed`).
 EOT
 type = string
 default = null
 sensitive = true
}

variable "split_tunneling" {
 description = <<-EOT
 Optional. Enables or disables split tunneling for Portal Access resources. Possible values
 (as literal strings, not bool): "true", "false". Marked `optional, computed` in the live
 provider schema -- null (the default) lets the BIG-IP device apply/report its own computed
 value rather than this module fabricating one.
 EOT
 type = string
 default = null

 validation {
 condition = var.split_tunneling == null || contains(["true", "false"], var.split_tunneling)
 error_message = "split_tunneling, when set, must be one of the literal strings: \"true\", \"false\"."
 }
}

variable "request" {
 description = <<-EOT
 Optional. Inline "request" settings block (0 or 1 instance in the live schema's `set`
 nesting) controlling X-Forwarded header insertion and request header rewriting. null (the
 default) omits the block entirely, matching the provider's own optional nesting.

 Object fields (each optional; possible values "enabled"/"disabled"; null = provider
 computed default):
 - insert_xfwd_for: Add the X-Forwarded-For (XFF) header.
 - insert_xfwd_host: Add the X-Forwarded-Host header.
 - insert_xfwd_protocol: Add the X-Forwarded-Proto header.
 - rewrite_headers: Rewrite headers in Request settings.
 EOT
 type = object({
 insert_xfwd_for = optional(string)
 insert_xfwd_host = optional(string)
 insert_xfwd_protocol = optional(string)
 rewrite_headers = optional(string)
 })
 default = null

 validation {
 condition = var.request == null ? true: alltrue([
 for v in [
 var.request.insert_xfwd_for,
 var.request.insert_xfwd_host,
 var.request.insert_xfwd_protocol,
 var.request.rewrite_headers,
 ]: v == null || contains(["enabled", "disabled"], v)
 ])
 error_message = "Each set field in var.request, when set, must be one of: enabled, disabled."
 }
}

variable "response" {
 description = <<-EOT
 Optional. Inline "response" settings block (0 or 1 instance in the live schema's `set`
 nesting) controlling response content/header rewriting. null (the default) omits the block
 entirely, matching the provider's own optional nesting.

 Object fields (each optional; possible values "enabled"/"disabled"; null = provider
 computed default):
 - rewrite_content: Rewrite links in response content.
 - rewrite_headers: Rewrite headers in the response.
 EOT
 type = object({
 rewrite_content = optional(string)
 rewrite_headers = optional(string)
 })
 default = null

 validation {
 condition = var.response == null ? true: alltrue([
 for v in [var.response.rewrite_content, var.response.rewrite_headers]:
 v == null || contains(["enabled", "disabled"], v)
 ])
 error_message = "Each set field in var.response, when set, must be one of: enabled, disabled."
 }
}

variable "cookie_rules" {
 description = <<-EOT
 Optional. Cookie rewrite rules, rendered as an inline "cookie_rules" dynamic block directly
 on bigip_ltm_profile_rewrite.this (NOT a separate for_each child resource -- see SCOPE.md
 Design intent: cookie_rules is a repeating `set` block in the live schema, distinct from the
 bigip_ltm_profile_rewrite_uri_rules companion resource). Keyed by each rule's own `rule_name`
 -- the record's natural, already-unique key -- so adding or removing one cookie rule never
 re-indexes its siblings in the Terraform plan. Defaults to an empty map so main.tf never
 needs a null guard before iterating.

 Object fields (all required, mirroring the provider's own Argument Reference 1:1, minus
 rule_name, which this module derives from the map key):
 - client_domain: Client-side cookie domain to match.
 - client_path: Client-side cookie path to match.
 - server_domain: Server-side cookie domain to rewrite to.
 - server_path: Server-side cookie path to rewrite to.

 Example:
 {
 cookie1 = {
 client_domain = "wrong.com"
 client_path = "/this/"
 server_domain = "wrong.com"
 server_path = "/this/"
 }
 }
 EOT
 type = map(object({
 client_domain = string
 client_path = string
 server_domain = string
 server_path = string
 }))
 default = {}
}

variable "uri_rules" {
 description = <<-EOT
 Optional. URI rewrite rules, each rendered as a separate bigip_ltm_profile_rewrite_uri_rules
 child resource (for_each, never count), keyed by each rule's own `rule_name` -- the record's
 natural, already-unique key on this rewrite profile -- so adding or removing one URI rule
 never re-indexes its siblings in the Terraform plan. Defaults to an empty map so main.tf
 never needs a null guard before iterating.

 Object fields (mirror bigip_ltm_profile_rewrite_uri_rules' own Argument Reference 1:1, minus
 `profile_name` (supplied automatically from this module's own keystone) and `rule_name`
 (derived from the map key)):
 - rule_type: (optional) Type of the uri rule. Possible values: "request", "response",
 "both". Provider-documented default: "both" -- baked in via optional(...).
 - client: (required) Client-side URI match. The live schema enforces at least one
 `client` block instance (min_items = 1), so this module models it as a
 required object rather than an optional one.
 - host: (required) Host part of the uri, e.g. "www.foo.com".
 - scheme: (required) Scheme part of the uri, e.g. "https", "ftp".
 - path: (optional) Path part of the uri, must end with "/". Provider-documented
 default: "/" -- baked in via optional(...).
 - port: (optional) Port part of the uri. Provider-documented default: "none" --
 baked in via optional(...).
 - server: (required) Server-side URI rewrite target. Same shape and defaults as
 `client` above; the live schema enforces at least one `server` block
 instance (min_items = 1) as well.

 Example:
 {
 tf_rule = {
 rule_type = "request"
 client = {
 host = "www.foo.com"
 scheme = "https"
 }
 server = {
 host = "www.bar.com"
 scheme = "https"
 path = "/this/"
 port = "8888"
 }
 }
 }
 EOT
 type = map(object({
 rule_type = optional(string, "both")
 client = object({
 host = string
 scheme = string
 path = optional(string, "/")
 port = optional(string, "none")
 })
 server = object({
 host = string
 scheme = string
 path = optional(string, "/")
 port = optional(string, "none")
 })
 }))
 default = {}

 validation {
 condition = alltrue([for k, r in var.uri_rules: contains(["request", "response", "both"], r.rule_type)])
 error_message = "Each uri_rules[*].rule_type must be one of: request, response, both."
 }
}
