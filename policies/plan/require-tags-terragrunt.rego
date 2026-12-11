# Require team, environment and cost-center tags on new resources.
#
# Vendor: Terragrunt. Spacelift keys the Terragrunt input by project, one entry
# per Terragrunt module, each with its own resource_changes. The block is absent
# (not null) on non-Terragrunt stacks, so the policy produces nothing there.
# Type: PLAN. Same rule and rollout mode as require-tags-terraform.rego.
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
	some project, project_plan in input.terragrunt
	some resource in project_plan.resource_changes
	"create" in resource.change.actions

	after := resource.change.after
	"tags" in object.keys(after)

	present := {key |
		some attr in ["tags", "tags_all"]
		is_object(after[attr])
		some key in object.keys(after[attr])
	}

	missing := required_tags - present
	count(missing) > 0
	msg := sprintf("%s: %s is missing required tags: %v", [project, resource.address, missing])
}

sample if count(missing_tags) > 0
