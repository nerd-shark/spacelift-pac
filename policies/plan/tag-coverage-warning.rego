# Flag stacks that no tagging rule in this library can read.
#
# Vendors: any. Attachment only guarantees a policy is evaluated. The tag rules
# here read input.terraform (Terraform, OpenTofu), input.terragrunt and
# input.pulumi; on a CloudFormation, Kubernetes or Ansible stack all three are
# empty and every tag rule passes silently. This policy makes that visible.
# Type: PLAN. Attach with autoattach:*.
#
# On autodeploy stacks the warning pauses each tracked run for review. That is
# deliberate pressure to decide, per vendor, whether to write a rule or accept
# the gap. Once decided, swap autoattach:* for a label on the stacks still in
# question so the warning stops on the rest.
package spacelift

covered if input.terraform != null

covered if input.pulumi != null

covered if is_object(input.terragrunt)

warn contains "No tagging rule in the policy library reads this stack's IaC vendor; its resources are not tag-checked" if {
	not covered
}
