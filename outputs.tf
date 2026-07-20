# outputs.tf -- terraform-bigip-ltm-profile-rewrite
#
# name first (BIG-IP's practical cross-reference key), then id, then child reference maps.
# See SCOPE.md "Emits" for the cross-module contract these outputs satisfy.

output "name" {
 description = "Full-path name of the rewrite profile (e.g. \"/Common/my-rewrite-profile\"). Consumed by terraform-bigip-ltm-virtual-server and any other sibling module that attaches a rewrite profile by full path."
 value = bigip_ltm_profile_rewrite.this.name
}

output "id" {
 description = "Provider-internal id of the rewrite profile. Rarely consumed directly -- full-path name is the practical cross-reference key on BIG-IP."
 value = bigip_ltm_profile_rewrite.this.id
}

output "uri_rule_ids" {
 description = "Map of URI rewrite rule ids, keyed the same as var.uri_rules. Diagnostics only -- not intended as a cross-module wiring input."
 value = { for k, v in bigip_ltm_profile_rewrite_uri_rules.uri_rules: k => v.id }
}
