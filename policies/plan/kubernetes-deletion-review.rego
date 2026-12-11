# Send Kubernetes deletions to a human.
#
# Vendor: Kubernetes. Spacelift labels everything a Kubernetes stack applies and
# prunes objects that disappear from the manifests, so deleting a file in Git
# deletes the live object. This policy warns on every deletion in the plan.
# Type: PLAN. Attach with autoattach:production.
#
# The Kubernetes vendor block is passed through as kubectl produced it, so the
# policy reads Spacelift's vendor-neutral change list (input.spacelift.run.changes)
# instead. Confirm the entity_vendor value against a sampled run in the policy
# workbench before you rely on it.
package spacelift

kubernetes_change(change) if lower(change.entity.entity_vendor) == "kubernetes"

warn contains msg if {
	some change in input.spacelift.run.changes
	change.phase == "plan"
	change.action == "deleted"
	kubernetes_change(change)
	msg := sprintf("This run deletes %s from the cluster; confirm the manifest was meant to go", [change.entity.address])
}

sample if count(warn) > 0
