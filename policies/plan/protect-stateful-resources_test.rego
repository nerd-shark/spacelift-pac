package spacelift_test

import data.spacelift

# 2026-12-10T12:00:00Z
now_ns := time.parse_rfc3339_ns("2026-12-10T12:00:00Z")

deletion(address, type) := {"action": "deleted", "phase": "plan", "entity": {"address": address, "type": type}}

run(labels, changes) := {"spacelift": {
	"request": {"timestamp_ns": now_ns},
	"stack": {"labels": labels},
	"run": {"changes": changes},
}}

test_terraform_database_deletion_is_denied if {
	result := spacelift.deny with input as run(["production"], [deletion("aws_db_instance.orders", "aws_db_instance")])
	result == {"aws_db_instance.orders is stateful and would be deleted. If that is intended, add the stack label exception:stateful-delete:YYYY-MM-DD for the day the work ends"}
}

test_pulumi_and_cloudformation_types_are_covered if {
	inp := run([], [
		deletion("urn:pulumi:prod::app::aws:dynamodb/table:Table::orders", "aws:dynamodb/table:Table"),
		deletion("OrdersBucket", "AWS::S3::Bucket"),
	])
	count(spacelift.deny) == 2 with input as inp
}

test_stateless_deletion_is_allowed if {
	count(spacelift.deny) == 0 with input as run([], [deletion("aws_lambda_function.api", "aws_lambda_function")])
}

test_additions_and_updates_are_allowed if {
	inp := run([], [
		{"action": "added", "phase": "plan", "entity": {"address": "aws_db_instance.new", "type": "aws_db_instance"}},
		{"action": "changed", "phase": "plan", "entity": {"address": "aws_s3_bucket.logs", "type": "aws_s3_bucket"}},
	])
	count(spacelift.deny) == 0 with input as inp
}

test_unexpired_exception_turns_the_denial_into_a_warning if {
	inp := run(["production", "exception:stateful-delete:2026-12-12"], [deletion("aws_s3_bucket.old_exports", "aws_s3_bucket")])
	count(spacelift.deny) == 0 with input as inp
	result := spacelift.warn with input as inp
	result == {"aws_s3_bucket.old_exports will be deleted under exception exception:stateful-delete:2026-12-12"}
}

test_exception_lasts_until_the_end_of_its_day if {
	inp := run(["exception:stateful-delete:2026-12-10"], [deletion("aws_s3_bucket.old_exports", "aws_s3_bucket")])
	count(spacelift.deny) == 0 with input as inp
}

test_expired_exception_no_longer_applies if {
	inp := run(["exception:stateful-delete:2026-12-09"], [deletion("aws_s3_bucket.old_exports", "aws_s3_bucket")])
	count(spacelift.deny) == 1 with input as inp
	count(spacelift.warn) == 0 with input as inp
}

test_latest_of_several_exceptions_is_reported if {
	labels := ["exception:stateful-delete:2026-12-11", "exception:stateful-delete:2026-12-20"]
	result := spacelift.warn with input as run(labels, [deletion("aws_s3_bucket.x", "aws_s3_bucket")])
	result == {"aws_s3_bucket.x will be deleted under exception exception:stateful-delete:2026-12-20"}
}

test_deletion_is_sampled if {
	spacelift.sample with input as run([], [deletion("aws_db_instance.orders", "aws_db_instance")])
}
