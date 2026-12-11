# One example stack per IaC vendor, created only when create_example_stacks is
# true. They exist to show how labels pick up policies: none of these resources
# attaches a policy, yet every stack below ends up covered.
#
# Production stacks keep autodeploy off. With autodeploy on, a tracked run never
# waits in the unconfirmed state, so the approval policy isn't consulted.

locals {
  example_stacks = var.create_example_stacks ? toset(["enabled"]) : toset([])
}

resource "spacelift_stack" "payments_terraform" {
  for_each = local.example_stacks

  name         = "payments-production"
  description  = "Terraform. Picks up the tag, stateful-resource and two-reviewer policies."
  repository   = var.example_repository
  branch       = var.example_branch
  project_root = "terraform/payments"
  space_id     = var.space_id
  autodeploy   = false
  labels       = ["production"]
}

resource "spacelift_stack" "analytics_opentofu" {
  for_each = local.example_stacks

  opentofu {}

  name         = "analytics-staging"
  description  = "OpenTofu. Read through input.terraform, so the Terraform tag rule covers it; only the autoattach:* policies apply."
  repository   = var.example_repository
  branch       = var.example_branch
  project_root = "opentofu/analytics"
  space_id     = var.space_id
  autodeploy   = true
  labels       = ["staging"]
}

resource "spacelift_stack" "network_terragrunt" {
  for_each = local.example_stacks

  terragrunt {
    tool                 = "OPEN_TOFU"
    use_state_management = true
  }

  name         = "network-production"
  description  = "Terragrunt. Tags are checked per project by require-tags-terragrunt."
  repository   = var.example_repository
  branch       = var.example_branch
  project_root = "terragrunt/live/prod"
  space_id     = var.space_id
  autodeploy   = false
  labels       = ["production"]
}

resource "spacelift_stack" "orders_pulumi" {
  for_each = local.example_stacks

  pulumi {
    login_url  = var.pulumi_login_url
    stack_name = "orders-prod"
  }

  name         = "orders-production"
  description  = "Pulumi. Tags are checked against preview steps by require-tags-pulumi."
  repository   = var.example_repository
  branch       = var.example_branch
  project_root = "pulumi/orders"
  runner_image = "public.ecr.aws/t0p9w2l5/runner-pulumi-javascript:latest" # from the provider docs' Pulumi example
  space_id     = var.space_id
  autodeploy   = false
  labels       = ["production", "pci"]
}

resource "spacelift_stack" "billing_cloudformation" {
  for_each = local.example_stacks

  cloudformation {
    entry_template_file = "template.yaml"
    region              = var.aws_region
    stack_name          = "billing-production"
    template_bucket     = var.cloudformation_template_bucket
  }

  name         = "billing-production"
  description  = "CloudFormation. No tag rule here reads change sets, so tag-coverage-warning flags it; replacements stop for review."
  repository   = var.example_repository
  branch       = var.example_branch
  project_root = "cloudformation/billing"
  space_id     = var.space_id
  autodeploy   = false
  labels       = ["production", "pci"]
}

resource "spacelift_stack" "platform_kubernetes" {
  for_each = local.example_stacks

  kubernetes {
    namespace = "platform"
  }

  name         = "platform-services-production"
  description  = "Kubernetes. Deletions stop for review; tag-coverage-warning flags it."
  repository   = var.example_repository
  branch       = var.example_branch
  project_root = "kubernetes/platform"
  space_id     = var.space_id
  autodeploy   = false
  labels       = ["production"]
}
