package spacelift_test

import data.spacelift

review(ulid) := {"author": ulid, "identity": {"ulid": ulid}, "session": {"login": ulid, "teams": []}}

run_input(state, type, creator, approvals, rejections) := {
	"run": {
		"state": state,
		"type": type,
		"creator_session": {"identity": {"ulid": creator}},
	},
	"reviews": {"current": {"approvals": approvals, "rejections": rejections}},
}

unconfirmed(approvals, rejections) := run_input("UNCONFIRMED", "TRACKED", "alice", approvals, rejections)

test_queued_run_needs_no_review if {
	spacelift.approve with input as run_input("QUEUED", "TRACKED", "alice", [], [])
}

test_task_needs_two_reviews if {
	not spacelift.approve with input as run_input("QUEUED", "TASK", "alice", [review("bob")], [])
}

test_unconfirmed_run_with_one_approval_waits if {
	inp := unconfirmed([review("bob")], [])
	not spacelift.approve with input as inp
	not spacelift.reject with input as inp
}

test_two_other_reviewers_approve if {
	inp := unconfirmed([review("bob"), review("carol")], [])
	spacelift.approve with input as inp
	not spacelift.reject with input as inp
}

test_a_rejection_blocks_approval if {
	not spacelift.approve with input as unconfirmed([review("bob"), review("carol")], [review("dave")])
}

test_creator_approving_first_fails_the_run if {
	inp := unconfirmed([review("alice")], [])
	spacelift.reject with input as inp
	not spacelift.approve with input as inp
}

# approve and reject both true: Spacelift treats that as Undecided, so the run waits.
test_creator_approving_after_a_colleague_cannot_carry_the_run if {
	inp := unconfirmed([review("bob"), review("alice")], [])
	spacelift.approve with input as inp
	spacelift.reject with input as inp
}

test_machine_triggered_run_has_no_creator_identity if {
	inp := {
		"run": {"state": "UNCONFIRMED", "type": "TRACKED", "creator_session": {"machine": true}},
		"reviews": {"current": {"approvals": [review("bob"), review("carol")], "rejections": []}},
	}
	spacelift.approve with input as inp
	not spacelift.reject with input as inp
}
