package spacelift_test

import data.spacelift

k8s_change(action, address) := {
	"action": action,
	"phase": "plan",
	"entity": {"address": address, "entity_vendor": "kubernetes", "type": "Deployment"},
}

run_changes(changes) := {"spacelift": {"run": {"changes": changes}}, "terraform": null}

test_deletion_warns if {
	result := spacelift.warn with input as run_changes([k8s_change("deleted", "apps/v1/Deployment/payments/api")])
	result == {"This run deletes apps/v1/Deployment/payments/api from the cluster; confirm the manifest was meant to go"}
}

test_vendor_name_is_case_insensitive if {
	change := json.patch(k8s_change("deleted", "v1/Service/payments/api"), [{"op": "replace", "path": "/entity/entity_vendor", "value": "Kubernetes"}])
	count(spacelift.warn) == 1 with input as run_changes([change])
}

test_additions_and_changes_are_quiet if {
	inp := run_changes([k8s_change("added", "a"), k8s_change("changed", "b")])
	count(spacelift.warn) == 0 with input as inp
}

test_deletions_from_other_vendors_are_ignored if {
	change := {"action": "deleted", "phase": "plan", "entity": {"address": "aws_s3_bucket.x", "entity_vendor": "terraform"}}
	count(spacelift.warn) == 0 with input as run_changes([change])
}

test_apply_phase_changes_are_ignored if {
	change := json.patch(k8s_change("deleted", "a"), [{"op": "replace", "path": "/phase", "value": "apply"}])
	count(spacelift.warn) == 0 with input as run_changes([change])
}
