# Sample Terraform stack used to produce testdata/terraform-aws-plan.json, a real
# plan that the tag policy's tests run against. It plans without AWS access:
# the provider skips credential checks, and creating resources needs no refresh.
#
#   terraform init
#   terraform plan -out tfplan
#   terraform show -json tfplan > plan.json
#
# Point a Spacelift stack at this directory to see the tag policy fire for real.

terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  access_key                  = "plan-only"
  secret_key                  = "plan-only"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

# Same provider with default_tags, the way most AWS estates set cost-center.
provider "aws" {
  alias                       = "with_defaults"
  region                      = "us-east-1"
  access_key                  = "plan-only"
  secret_key                  = "plan-only"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true

  default_tags {
    tags = {
      cost-center = "cc-1234"
    }
  }
}

# No tags, no provider defaults: the case a tags_all-only rule misses.
resource "aws_s3_bucket" "audit_logs" {
  bucket = "example-audit-logs"
}

# Two of the three required tags.
resource "aws_s3_bucket" "exports" {
  bucket = "example-exports"

  tags = {
    team        = "payments"
    environment = "production"
  }
}

# All three required tags.
resource "aws_s3_bucket" "reports" {
  bucket = "example-reports"

  tags = {
    team        = "payments"
    environment = "production"
    cost-center = "cc-1234"
  }
}

# cost-center comes from the provider's default_tags, so it shows up in tags_all.
resource "aws_s3_bucket" "invoices" {
  provider = aws.with_defaults
  bucket   = "example-invoices"

  tags = {
    team        = "payments"
    environment = "production"
  }
}

# A resource type with no tags attribute; the policy must skip it.
resource "aws_s3_bucket_public_access_block" "reports" {
  bucket                  = aws_s3_bucket.reports.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
