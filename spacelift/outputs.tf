output "policy_ids" {
  description = "Spacelift policy IDs by name."
  value       = { for name, policy in spacelift_policy.this : name => policy.id }
}
