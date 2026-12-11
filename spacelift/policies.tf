# Every policy in ../policies, managed as a Spacelift resource.
#
# Attachment is by label, so nobody wires a policy to a stack by hand:
#   autoattach:*           every stack and module in the space and its children
#   autoattach:production  stacks labeled production
#   autoattach:pci         stacks labeled pci
#
# A policy that reads the wrong vendor's input block matches nothing and passes,
# which is why the tag rule exists once per vendor and tag-coverage-warning flags
# the vendors none of them can read.

locals {
  policies = {
    "require-tags-terraform" = {
      type        = "PLAN"
      file        = "plan/require-tags-terraform.rego"
      labels      = ["autoattach:*"]
      description = "Terraform and OpenTofu: new resources need team, environment and cost-center tags. Fails pull request runs, warns on tracked runs."
    }
    "require-tags-terragrunt" = {
      type        = "PLAN"
      file        = "plan/require-tags-terragrunt.rego"
      labels      = ["autoattach:*"]
      description = "Terragrunt: the same tag rule, checked per project."
    }
    "require-tags-pulumi" = {
      type        = "PLAN"
      file        = "plan/require-tags-pulumi.rego"
      labels      = ["autoattach:*"]
      description = "Pulumi: the same tag rule against pulumi preview steps."
    }
    "tag-coverage-warning" = {
      type        = "PLAN"
      file        = "plan/tag-coverage-warning.rego"
      labels      = ["autoattach:*"]
      description = "Warns on stacks whose IaC vendor no tag rule can read (CloudFormation, Kubernetes, Ansible)."
    }
    "drift-reconciliation-review" = {
      type        = "PLAN"
      file        = "plan/drift-reconciliation-review.rego"
      labels      = ["autoattach:*"]
      description = "Drift runs that would change resources stop for a human before reconciling."
    }
    "protect-stateful-resources" = {
      type        = "PLAN"
      file        = "plan/protect-stateful-resources.rego"
      labels      = ["autoattach:production"]
      description = "Blocks deleting databases, buckets and file systems unless the stack carries an unexpired exception:stateful-delete:YYYY-MM-DD label."
    }
    "cloudformation-replacement-review" = {
      type        = "PLAN"
      file        = "plan/cloudformation-replacement-review.rego"
      labels      = ["autoattach:production"]
      description = "CloudFormation: resource replacements and deletions in the change set stop for review."
    }
    "kubernetes-deletion-review" = {
      type        = "PLAN"
      file        = "plan/kubernetes-deletion-review.rego"
      labels      = ["autoattach:production"]
      description = "Kubernetes: objects the run would prune from the cluster stop for review."
    }
    "production-two-reviewers" = {
      type        = "APPROVAL"
      file        = "approval/production-two-reviewers.rego"
      labels      = ["autoattach:production"]
      description = "Production applies and tasks need two approvals, no rejections, and not the run's creator."
    }
    "role-based-approval" = {
      type        = "APPROVAL"
      file        = "approval/role-based-approval.rego"
      labels      = ["autoattach:pci"]
      description = "PCI stacks: a Director alone, or DevOps and Security together, from someone other than the run's creator."
    }
  }
}

resource "spacelift_policy" "this" {
  for_each = local.policies

  name        = each.key
  description = each.value.description
  type        = each.value.type
  body        = file("${path.module}/../policies/${each.value.file}")
  engine_type = "REGO_V1"
  space_id    = var.space_id
  labels      = each.value.labels
}
