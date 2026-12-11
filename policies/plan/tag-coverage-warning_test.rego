package spacelift_test

import data.spacelift

# Only the stack's own vendor block is populated; the others are null, except
# terragrunt, which is absent on non-Terragrunt stacks.
vendor_input(block, value) := object.union(
	{"terraform": null, "pulumi": null, "cloudformation": null, "kubernetes": null, "ansible": null},
	{block: value},
)

test_terraform_stack_is_covered if {
	count(spacelift.warn) == 0 with input as vendor_input("terraform", {"resource_changes": []})
}

test_pulumi_stack_is_covered if {
	count(spacelift.warn) == 0 with input as vendor_input("pulumi", {"steps": []})
}

test_terragrunt_stack_is_covered if {
	count(spacelift.warn) == 0 with input as vendor_input("terragrunt", {})
}

test_cloudformation_stack_is_flagged if {
	count(spacelift.warn) == 1 with input as vendor_input("cloudformation", {"changes": []})
}

test_kubernetes_stack_is_flagged if {
	count(spacelift.warn) == 1 with input as vendor_input("kubernetes", {})
}

test_ansible_stack_is_flagged if {
	count(spacelift.warn) == 1 with input as vendor_input("ansible", {})
}
