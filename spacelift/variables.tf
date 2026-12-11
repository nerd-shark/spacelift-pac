variable "space_id" {
  description = "Space that holds the policies. Wildcard (autoattach:*) policies cover this space and every space that inherits from it, so organization-wide baselines belong in root."
  type        = string
  default     = "root"
}

variable "create_example_stacks" {
  description = "Create one example stack per IaC vendor so the policies have something to attach to. Leave false to manage only the policies."
  type        = bool
  default     = false
}

variable "example_repository" {
  description = "Repository (without the owner part) that holds the example stacks' code."
  type        = string
  default     = "infrastructure"
}

variable "example_branch" {
  description = "Branch the example stacks track."
  type        = string
  default     = "main"
}

variable "aws_region" {
  description = "Region for the example CloudFormation stack."
  type        = string
  default     = "us-east-1"
}

variable "cloudformation_template_bucket" {
  description = "S3 bucket Spacelift uploads CloudFormation templates to. The name must not contain periods."
  type        = string
  default     = "example-cfn-templates"
}

variable "pulumi_login_url" {
  description = "State backend the example Pulumi stack logs into."
  type        = string
  default     = "s3://example-pulumi-state"
}
