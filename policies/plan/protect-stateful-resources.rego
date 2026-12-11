# Block deletion of stateful resources, with an exception that expires.
#
# Vendors: any. The policy reads Spacelift's vendor-neutral change list
# (input.spacelift.run.changes), and the type list below holds each vendor's own
# names for the same AWS services. Type: PLAN. Attach with autoattach:production.
#
# Exception: a stack label of the form
#   exception:stateful-delete:YYYY-MM-DD
# allows deletions on that stack until the end of that day (UTC). The deletion
# still produces a warning naming the exception, so the run log records it.
# Labels are set by whoever administers the stack, so the label's change history
# in Spacelift is the exception's audit trail. Remove it when the work is done.
package spacelift

stateful_types := {
	# Terraform and OpenTofu
	"aws_db_instance",
	"aws_rds_cluster",
	"aws_dynamodb_table",
	"aws_s3_bucket",
	"aws_efs_file_system",
	"aws_elasticache_replication_group",
	# Pulumi
	"aws:rds/instance:Instance",
	"aws:rds/cluster:Cluster",
	"aws:dynamodb/table:Table",
	"aws:s3/bucket:Bucket",
	"aws:s3/bucketV2:BucketV2",
	"aws:efs/fileSystem:FileSystem",
	# CloudFormation
	"AWS::RDS::DBInstance",
	"AWS::RDS::DBCluster",
	"AWS::DynamoDB::Table",
	"AWS::S3::Bucket",
	"AWS::EFS::FileSystem",
}

exception_prefix := "exception:stateful-delete:"

stateful_deletions contains change.entity.address if {
	some change in input.spacelift.run.changes
	change.phase == "plan"
	change.action == "deleted"
	change.entity.type in stateful_types
}

# The latest expiry among the stack's exception labels that hasn't passed yet.
active_exception_expiry := max(expiries) if {
	expiries := {day |
		some label in input.spacelift.stack.labels
		startswith(label, exception_prefix)
		day := substring(label, count(exception_prefix), -1)
		end_of_day := time.add_date(time.parse_ns("2006-01-02", day), 0, 0, 1)
		input.spacelift.request.timestamp_ns < end_of_day
	}
	count(expiries) > 0
}

deny contains msg if {
	not active_exception_expiry
	some address in stateful_deletions
	msg := sprintf(
		"%s is stateful and would be deleted. If that is intended, add the stack label %sYYYY-MM-DD for the day the work ends",
		[address, exception_prefix],
	)
}

warn contains msg if {
	expiry := active_exception_expiry
	some address in stateful_deletions
	msg := sprintf("%s will be deleted under exception %s%s", [address, exception_prefix, expiry])
}

sample if count(stateful_deletions) > 0
