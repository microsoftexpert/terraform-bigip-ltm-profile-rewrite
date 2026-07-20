# main.tf -- terraform-bigip-ltm-profile-rewrite
#
# Keystone: bigip_ltm_profile_rewrite.this
# Children: bigip_ltm_profile_rewrite_uri_rules.uri_rules (for_each, keyed by var.uri_rules'
# own map keys -- each key is the rule's own rule_name)
#
# cookie_rules is NOT a second for_each child resource -- it is an inline repeating "set" block
# on bigip_ltm_profile_rewrite itself (see SCOPE.md Design intent), rendered here as a dynamic
# block over var.cookie_rules.
#
# Ordering note: this module's uri_rules children reference the keystone profile by its own
# `name` output (bigip_ltm_profile_rewrite.this.name), so Terraform's implicit dependency graph
# always creates the profile before any of its uri_rules.

resource "bigip_ltm_profile_rewrite" "this" {
 name = var.name
 rewrite_mode = var.rewrite_mode
 defaults_from = try(var.defaults_from, null)

 bypass_list = var.bypass_list
 rewrite_list = var.rewrite_list

 cache_type = var.cache_type

 ca_file = try(var.ca_file, null)
 crl_file = try(var.crl_file, null)
 signing_cert = try(var.signing_cert, null)
 signing_key = try(var.signing_key, null)
 signing_key_password = try(var.signing_key_password, null)
 split_tunneling = try(var.split_tunneling, null)

 dynamic "request" {
 for_each = var.request == null ? []: [var.request]
 content {
 insert_xfwd_for = try(request.value.insert_xfwd_for, null)
 insert_xfwd_host = try(request.value.insert_xfwd_host, null)
 insert_xfwd_protocol = try(request.value.insert_xfwd_protocol, null)
 rewrite_headers = try(request.value.rewrite_headers, null)
 }
 }

 dynamic "response" {
 for_each = var.response == null ? []: [var.response]
 content {
 rewrite_content = try(response.value.rewrite_content, null)
 rewrite_headers = try(response.value.rewrite_headers, null)
 }
 }

 dynamic "cookie_rules" {
 for_each = var.cookie_rules
 content {
 rule_name = cookie_rules.key
 client_domain = cookie_rules.value.client_domain
 client_path = cookie_rules.value.client_path
 server_domain = cookie_rules.value.server_domain
 server_path = cookie_rules.value.server_path
 }
 }
}

resource "bigip_ltm_profile_rewrite_uri_rules" "uri_rules" {
 for_each = var.uri_rules

 profile_name = bigip_ltm_profile_rewrite.this.name
 rule_name = each.key
 rule_type = try(each.value.rule_type, null)

 client {
 host = each.value.client.host
 scheme = each.value.client.scheme
 path = try(each.value.client.path, null)
 port = try(each.value.client.port, null)
 }

 server {
 host = each.value.server.host
 scheme = each.value.server.scheme
 path = try(each.value.server.path, null)
 port = try(each.value.server.port, null)
 }
}
