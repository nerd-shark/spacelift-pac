package spacelift_test

import data.spacelift

all_tags := {"team": "payments", "environment": "production", "cost-center": "cc-1234"}

plan(run_type, changes) := {
	"spacelift": {"run": {"type": run_type}},
	"terraform": {"resource_changes": changes},
}

create(address, after) := {
	"address": address,
	"type": split(address, ".")[0],
	"change": {"actions": ["create"], "after": after},
}

# The case the policy exists for: no tags and no provider default_tags.
# Terraform puts "tags": null in the plan and leaves tags_all out (unknown until apply).
test_untagged_bucket_without_defaults_is_denied_on_proposed_run if {
	result := spacelift.deny with input as plan("PROPOSED", [create("aws_s3_bucket.audit_logs", {"bucket": "audit-logs", "tags": null})])
	result == {`aws_s3_bucket.audit_logs is missing required tags: {"cost-center", "environment", "team"}`}
}

test_untagged_bucket_is_a_warning_on_tracked_run if {
	inp := plan("TRACKED", [create("aws_s3_bucket.audit_logs", {"tags": null})])
	count(spacelift.warn) == 1 with input as inp
	count(spacelift.deny) == 0 with input as inp
}

test_partially_tagged_resource_names_only_the_missing_tag if {
	after := {"tags": {"team": "payments", "environment": "production"}}
	result := spacelift.deny with input as plan("PROPOSED", [create("aws_s3_bucket.audit_logs", after)])
	result == {`aws_s3_bucket.audit_logs is missing required tags: {"cost-center"}`}
}

test_fully_tagged_resource_passes if {
	inp := plan("PROPOSED", [create("aws_s3_bucket.audit_logs", {"tags": all_tags})])
	count(spacelift.deny) == 0 with input as inp
	not spacelift.sample with input as inp
}

test_provider_default_tags_in_tags_all_count if {
	after := {"tags": {"team": "payments"}, "tags_all": all_tags}
	count(spacelift.deny) == 0 with input as plan("PROPOSED", [create("aws_s3_bucket.audit_logs", after)])
}

test_resource_type_without_tags_attribute_is_skipped if {
	count(spacelift.deny) == 0 with input as plan("PROPOSED", [create("random_id.suffix", {"byte_length": 4})])
}

test_updates_are_not_checked if {
	change := {"address": "aws_s3_bucket.old", "change": {"actions": ["update"], "after": {"tags": null}}}
	count(spacelift.deny) == 0 with input as plan("PROPOSED", [change])
}

test_violation_is_sampled_for_the_workbench if {
	spacelift.sample with input as plan("TRACKED", [create("aws_s3_bucket.audit_logs", {"tags": null})])
}

# The tests below run against a real plan: testdata/terraform_aws_plan/plan.json,
# produced by `terraform show -json` from examples/terraform-aws. Load it with
#   opa test <policy> <test> testdata
real_plan(run_type) := {
	"spacelift": {"run": {"type": run_type}},
	"terraform": data.terraform_aws_plan,
}

test_real_plan_denies_exactly_the_two_undertagged_buckets if {
	result := spacelift.deny with input as real_plan("PROPOSED")
	result == {
		`aws_s3_bucket.audit_logs is missing required tags: {"cost-center", "environment", "team"}`,
		`aws_s3_bucket.exports is missing required tags: {"cost-center"}`,
	}
}

test_real_plan_untagged_bucket_has_no_tags_all_key if {
	some rc in data.terraform_aws_plan.resource_changes
	rc.address == "aws_s3_bucket.audit_logs"
	rc.change.after.tags == null
	not "tags_all" in object.keys(rc.change.after)
}

test_real_plan_on_tracked_run_only_warns if {
	count(spacelift.deny) == 0 with input as real_plan("TRACKED")
	count(spacelift.warn) == 2 with input as real_plan("TRACKED")
}

test_non_terraform_stack_produces_nothing if {
	inp := {"spacelift": {"run": {"type": "PROPOSED"}}, "terraform": null, "pulumi": {"steps": []}}
	count(spacelift.deny) == 0 with input as inp
	count(spacelift.warn) == 0 with input as inp
}
