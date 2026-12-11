# Send drift reconciliation to a human.
#
# Vendors: any. Drift detection schedules proposed runs and sets
# input.spacelift.run.drift_detection; with reconciliation turned on, drift
# triggers a tracked run that puts resources back to what the code says. That
# run can undo a fix someone made by hand during an incident, so this policy
# warns on every change a drift run would make. On an autodeploy stack the
# warning stops the run for review. Type: PLAN. Attach with autoattach:*.
package spacelift

warn contains msg if {
	input.spacelift.run.drift_detection
	some change in input.spacelift.run.changes
	change.phase == "plan"
	msg := sprintf(
		"Drift detection found %s %s; review before reconciling, in case a manual fix should go into code instead",
		[change.entity.address, change.action],
	)
}

sample if count(warn) > 0
