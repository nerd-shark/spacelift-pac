# Send CloudFormation replacements to a human.
#
# Vendor: CloudFormation. Spacelift passes the change set's changes through as
# input.cloudformation.changes, in the shape of the AWS DescribeChangeSet
# Change object (Type, ResourceChange.Action, .Replacement, ...).
# Type: PLAN. Attach with autoattach:production.
#
# A change set says when an update will replace a resource: CloudFormation
# creates a new physical resource and deletes the old one. That is the usual
# CloudFormation surprise, so the policy warns. On an autodeploy stack a warning
# stops a tracked run for review; on a pull request it shows in the run output.
#
# No tag rule here: AWS only puts property values in a change set
# (ResourceChange.AfterContext) when it is described with IncludePropertyValues,
# and Spacelift's docs don't say whether its input includes them. Look for
# AfterContext in a sampled run in the policy workbench before writing one;
# until then, check tags in the template with cfn-guard in CI, or set
# stack-level tags, which CloudFormation propagates.
package spacelift

replacing := {"True", "Conditional"}

warn contains msg if {
	some change in input.cloudformation.changes
	change.Type == "Resource"
	rc := change.ResourceChange
	rc.Action == "Modify"
	rc.Replacement in replacing
	msg := sprintf(
		"%s (%s) will be replaced (Replacement: %s); confirm the new resource and the deletion of the old one",
		[rc.LogicalResourceId, rc.ResourceType, rc.Replacement],
	)
}

warn contains msg if {
	some change in input.cloudformation.changes
	change.Type == "Resource"
	rc := change.ResourceChange
	rc.Action == "Remove"
	msg := sprintf("%s (%s) will be deleted", [rc.LogicalResourceId, rc.ResourceType])
}

sample if count(warn) > 0
