package spacelift_test

import data.spacelift

reviewer(ulid, teams) := {"identity": {"ulid": ulid}, "session": {"login": ulid, "teams": teams}}

pending(approvals, rejections) := {
	"run": {"state": "UNCONFIRMED", "type": "TRACKED", "creator_session": {"identity": {"ulid": "alice"}}},
	"reviews": {"current": {"approvals": approvals, "rejections": rejections}},
}

test_director_alone_approves if {
	spacelift.approve with input as pending([reviewer("dana", ["Director"])], [])
}

test_devops_alone_is_not_enough if {
	not spacelift.approve with input as pending([reviewer("bob", ["DevOps"])], [])
}

test_devops_and_security_together_approve if {
	spacelift.approve with input as pending([reviewer("bob", ["DevOps"]), reviewer("sam", ["Security"])], [])
}

test_one_person_in_both_teams_counts_for_both if {
	spacelift.approve with input as pending([reviewer("bob", ["DevOps", "Security"])], [])
}

test_creator_cannot_supply_a_role if {
	not spacelift.approve with input as pending([reviewer("alice", ["Director"])], [])
}

test_rejection_blocks_even_a_director if {
	not spacelift.approve with input as pending([reviewer("dana", ["Director"])], [reviewer("sam", ["Security"])])
}

test_missing_teams_attribute_waits_instead_of_approving if {
	not spacelift.approve with input as pending([{"identity": {"ulid": "dana"}, "session": {"login": "dana"}}], [])
}

test_non_pending_run_passes if {
	spacelift.approve with input as {"run": {"state": "QUEUED", "type": "TRACKED"}, "reviews": {"current": {"approvals": [], "rejections": []}}}
}
