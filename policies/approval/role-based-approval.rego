# Role-based approval: one Director alone, or DevOps and Security together.
#
# Type: APPROVAL. Attach by label to the stacks that need it, for example
# autoattach:pci. Adapted from Spacelift's example library
# (examples/approval/role-based-approval.rego, MIT License; see
# THIRD_PARTY_NOTICES.md), with self-approval blocked.
#
# Team names come from approval.session.teams: the teams the reviewer belonged
# to in that session. Under SAML they come from an attribute named exactly
# "Teams" (or a custom mapping onto it). If your identity provider doesn't send
# it, no rule matches and runs wait for approvals that can't arrive. That fails
# safe, but test it on a throwaway stack before production depends on it.
package spacelift

requires_approval if input.run.state == "UNCONFIRMED"

requires_approval if input.run.type == "TASK"

approve if not requires_approval

# Only reviews from someone other than the run's creator count toward a role.
independent_approvals contains approval if {
	some approval in input.reviews.current.approvals
	not by_creator(approval)
}

by_creator(approval) if approval.identity.ulid == input.run.creator_session.identity.ulid

approved_by(team) if {
	some approval in independent_approvals
	team in approval.session.teams
}

no_rejections if count(input.reviews.current.rejections) == 0

approve if {
	no_rejections
	approved_by("Director")
}

approve if {
	no_rejections
	approved_by("DevOps")
	approved_by("Security")
}

sample if requires_approval
