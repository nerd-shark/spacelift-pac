terraform {
  required_version = ">= 1.5"

  required_providers {
    spacelift = {
      source  = "spacelift-io/spacelift"
      version = "~> 1.0"
    }
  }
}

# Inside a Spacelift run the provider needs no settings: every run gets a
# short-lived SPACELIFT_API_TOKEN for its own account. To run it elsewhere, set
# SPACELIFT_API_KEY_ENDPOINT, SPACELIFT_API_KEY_ID and SPACELIFT_API_KEY_SECRET.
provider "spacelift" {}
