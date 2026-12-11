# Require team, environment and cost-center tags on new resources.
#
# Vendor: Pulumi. The plan arrives as input.pulumi.steps from `pulumi preview`.
# Type: PLAN. Same rule and rollout mode as require-tags-terraform.rego.
#
# Why this rule needs a type list: a Terraform plan lists every attribute, so an
# untagged bucket still carries "tags": null and the Terraform rule can tell a
# taggable resource from one that has no tags attribute. Pulumi inputs only hold
# what the program set, so an untagged bucket simply has no "tags" key. The
# policy therefore checks every resource that set tags, plus every resource whose
# type is in must_tag even when it set none. Extend must_tag for your estate.
package spacelift

required_tags := {"team", "environment", "cost-center"}

must_tag := {
	"aws:s3/bucket:Bucket",
	"aws:s3/bucketV2:BucketV2",
	"aws:ec2/instance:Instance",
	"aws:ec2/vpc:Vpc",
	"aws:rds/instance:Instance",
	"aws:rds/cluster:Cluster",
	"aws:dynamodb/table:Table",
	"aws:lambda/function:Function",
	"aws:eks/cluster:Cluster",
}

proposed := input.spacelift.run.type == "PROPOSED"

deny contains msg if {
	proposed
	some msg in missing_tags
}

warn contains msg if {
	not proposed
	some msg in missing_tags
}

creates := {"create", "create-replacement"}

missing_tags contains msg if {
	some step in input.pulumi.steps
	step.op in creates
	checked(step)

	inputs := object.get(step.new, "inputs", {})
	present := {key | some key in object.keys(object.get(inputs, "tags", {}))}

	missing := required_tags - present
	count(missing) > 0
	msg := sprintf("%s is missing required tags: %v", [step.urn, missing])
}

checked(step) if step.type in must_tag

checked(step) if "tags" in object.keys(object.get(step.new, "inputs", {}))

sample if count(missing_tags) > 0
