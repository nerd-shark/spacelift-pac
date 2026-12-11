package spacelift_test

import data.spacelift

create(address, after) := {"address": address, "change": {"actions": ["create"], "after": after}}

terragrunt(run_type, projects) := {
	"spacelift": {"run": {"type": run_type}},
	"terraform": null,
	"terragrunt": projects,
}

test_violation_names_the_project if {
	inp := terragrunt("PROPOSED", {
		"live/prod/network": {"resource_changes": [create("aws_vpc.main", {"tags": {"team": "net", "environment": "prod"}})]},
		"live/prod/data": {"resource_changes": [create("aws_s3_bucket.lake", {"tags": {"team": "data", "environment": "prod", "cost-center": "cc-9"}})]},
	})
	result := spacelift.deny with input as inp
	result == {`live/prod/network: aws_vpc.main is missing required tags: {"cost-center"}`}
}

test_every_project_is_checked if {
	inp := terragrunt("PROPOSED", {
		"a": {"resource_changes": [create("aws_s3_bucket.one", {"tags": null})]},
		"b": {"resource_changes": [create("aws_s3_bucket.two", {"tags": null})]},
	})
	count(spacelift.deny) == 2 with input as inp
}

test_tracked_run_warns_instead_of_failing if {
	inp := terragrunt("TRACKED", {"a": {"resource_changes": [create("aws_s3_bucket.one", {"tags": null})]}})
	count(spacelift.deny) == 0 with input as inp
	count(spacelift.warn) == 1 with input as inp
}

test_untaggable_types_are_skipped if {
	inp := terragrunt("PROPOSED", {"a": {"resource_changes": [create("random_id.x", {"byte_length": 4})]}})
	count(spacelift.deny) == 0 with input as inp
}

# On a plain Terraform stack the terragrunt key is absent, not null.
test_non_terragrunt_stack_produces_nothing if {
	inp := {"spacelift": {"run": {"type": "PROPOSED"}}, "terraform": {"resource_changes": [create("aws_s3_bucket.one", {"tags": null})]}}
	count(spacelift.deny) == 0 with input as inp
}
