package spacelift_test

import data.spacelift

changed_sg := {"action": "changed", "phase": "plan", "entity": {"address": "aws_security_group.api"}}

test_drift_run_with_changes_warns if {
	result := spacelift.warn with input as {"spacelift": {"run": {"drift_detection": true, "changes": [changed_sg]}}}
	result == {"Drift detection found aws_security_group.api changed; review before reconciling, in case a manual fix should go into code instead"}
}

test_drift_run_without_changes_is_quiet if {
	count(spacelift.warn) == 0 with input as {"spacelift": {"run": {"drift_detection": true, "changes": []}}}
}

test_normal_run_is_quiet if {
	count(spacelift.warn) == 0 with input as {"spacelift": {"run": {"drift_detection": false, "changes": [changed_sg]}}}
}
