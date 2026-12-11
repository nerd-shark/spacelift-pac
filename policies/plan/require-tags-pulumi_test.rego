package spacelift_test

import data.spacelift

all_tags := {"team": "payments", "environment": "production", "cost-center": "cc-1234"}

urn(type, name) := sprintf("urn:pulumi:prod::payments::%s::%s", [type, name])

step(op, type, name, inputs) := {
	"op": op,
	"type": type,
	"urn": urn(type, name),
	"new": {"type": type, "urn": urn(type, name), "custom": true, "inputs": inputs},
}

preview(run_type, steps) := {
	"spacelift": {"run": {"type": run_type}},
	"terraform": null,
	"pulumi": {"steps": steps},
}

# Pulumi leaves the tags key out entirely when the program sets none.
test_untagged_bucket_is_caught_by_type_list if {
	inp := preview("PROPOSED", [step("create", "aws:s3/bucket:Bucket", "audit-logs", {"acl": "private"})])
	result := spacelift.deny with input as inp
	result == {`urn:pulumi:prod::payments::aws:s3/bucket:Bucket::audit-logs is missing required tags: {"cost-center", "environment", "team"}`}
}

test_partial_tags_on_unlisted_type_are_still_checked if {
	inp := preview("PROPOSED", [step("create", "aws:sqs/queue:Queue", "jobs", {"tags": {"team": "payments"}})])
	count(spacelift.deny) == 1 with input as inp
}

test_unlisted_type_without_tags_is_skipped if {
	inp := preview("PROPOSED", [step("create", "aws:iam/rolePolicyAttachment:RolePolicyAttachment", "attach", {"role": "r"})])
	count(spacelift.deny) == 0 with input as inp
}

test_fully_tagged_bucket_passes if {
	inp := preview("PROPOSED", [step("create", "aws:s3/bucket:Bucket", "audit-logs", {"tags": all_tags})])
	count(spacelift.deny) == 0 with input as inp
}

test_replacement_is_checked_like_a_create if {
	inp := preview("PROPOSED", [step("create-replacement", "aws:rds/instance:Instance", "db", {})])
	count(spacelift.deny) == 1 with input as inp
}

test_same_and_update_steps_are_not_checked if {
	inp := preview("PROPOSED", [
		step("same", "aws:s3/bucket:Bucket", "a", {}),
		step("update", "aws:s3/bucket:Bucket", "b", {}),
	])
	count(spacelift.deny) == 0 with input as inp
}

test_tracked_run_warns if {
	inp := preview("TRACKED", [step("create", "aws:s3/bucket:Bucket", "audit-logs", {})])
	count(spacelift.deny) == 0 with input as inp
	count(spacelift.warn) == 1 with input as inp
}

test_non_pulumi_stack_produces_nothing if {
	inp := {"spacelift": {"run": {"type": "PROPOSED"}}, "terraform": {"resource_changes": []}, "pulumi": null}
	count(spacelift.deny) == 0 with input as inp
}
