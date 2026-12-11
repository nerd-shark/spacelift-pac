# Two approvals, no rejections, and the run's creator can't approve it.
#
# Type: APPROVAL. Attach with autoattach:production. The policy knows nothing
# about environments; production scope comes from the attachment label.
#
# Turn autodeploy off on stacks this protects. With autodeploy on, a tracked run
# never waits in the unconfirmed state, so the approval policy isn't consulted
# unless a plan policy warning forces the stop.
#
# Reviewers need write or admin access to the stack.
#
# Adapted from Spacelift's example library (two-approvals-no-rejections.rego and
# task-and-run-approvals.rego, MIT License); see THIRD_PARTY_NOTICES.md.
package spacelift

# Runs waiting to apply, and tasks, need human approval.
requires_approval if input.run.state == "UNCONFIRMED"

requires_approval if input.run.type == "TASK"

approve if not requires_approval

# Two approvals and no rejections.
approve if {
	count(input.reviews.current.approvals) > 1
	count(input.reviews.current.rejections) == 0
}

# Whoever triggered the run can't approve it. reject fails the run on the spot,
# so a creator who approves first kills the run; one who approves after a
# colleague leaves it Undecided (approve and reject both true). The identity
# fields exist only when a user with a resolved identity started the run, so
# machine-triggered runs never trip this.
reject if {
	some approval in input.reviews.current.approvals
	approval.identity.ulid == input.run.creator_session.identity.ulid
}

sample if requires_approval
