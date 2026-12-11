# Require team, environment and cost-center tags on new resources.
#
# Vendors: Terraform and OpenTofu (OpenTofu plans are mirrored under input.terraform).
# Type: PLAN. Attach with autoattach:* so every stack gets it; on other vendors
# input.terraform is null and the policy produces nothing.
#
# Rollout mode: pull request (PROPOSED) runs fail, tracked runs get a warning.
# Once the warnings have been cleaned up, drop `proposed` from the deny rule and
# delete the warn rule to enforce everywhere.
package spacelift

required_tags := {"team", "environment", "cost-center"}

proposed := input.spacelift.run.type == "PROPOSED"

deny contains msg if {
	proposed
	some msg in missing_tags
}

warn contains msg if {
	not proposed
	some msg in missing_tags
}

missing_tags contains msg if {
	some resource in input.terraform.resource_changes
	"create" in resource.change.actions

	# Skip resource types that have no tags attribute (random_id, IAM attachments, ...).
	after := resource.change.after
	"tags" in object.keys(after)

	# Resource tags plus AWS provider default_tags, which land in tags_all.
	# Don't read only tags_all: with no tags and no provider defaults, tags_all is
	# unknown until apply and missing from the plan JSON.
	present := {key |
		some attr in ["tags", "tags_all"]
		is_object(after[attr])
		some key in object.keys(after[attr])
	}

	missing := required_tags - present
	count(missing) > 0
	msg := sprintf("%s is missing required tags: %v", [resource.address, missing])
}

# Capture violating evaluations for the policy workbench.
sample if count(missing_tags) > 0
