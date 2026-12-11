package spacelift_test

import data.spacelift

change(action, logical_id, type, replacement) := {
	"Type": "Resource",
	"ResourceChange": {
		"Action": action,
		"LogicalResourceId": logical_id,
		"ResourceType": type,
		"Replacement": replacement,
	},
}

change_set(changes) := {"terraform": null, "cloudformation": {"changes": changes}}

test_replacement_warns if {
	result := spacelift.warn with input as change_set([change("Modify", "OrdersDb", "AWS::RDS::DBInstance", "True")])
	result == {"OrdersDb (AWS::RDS::DBInstance) will be replaced (Replacement: True); confirm the new resource and the deletion of the old one"}
}

test_conditional_replacement_warns if {
	count(spacelift.warn) == 1 with input as change_set([change("Modify", "Bucket", "AWS::S3::Bucket", "Conditional")])
}

test_in_place_modify_is_quiet if {
	count(spacelift.warn) == 0 with input as change_set([change("Modify", "Fn", "AWS::Lambda::Function", "False")])
}

test_removal_warns if {
	result := spacelift.warn with input as change_set([change("Remove", "OldQueue", "AWS::SQS::Queue", "")])
	result == {"OldQueue (AWS::SQS::Queue) will be deleted"}
}

test_additions_are_quiet if {
	inp := change_set([change("Add", "NewTopic", "AWS::SNS::Topic", "")])
	count(spacelift.warn) == 0 with input as inp
	not spacelift.sample with input as inp
}

test_non_cloudformation_stack_produces_nothing if {
	count(spacelift.warn) == 0 with input as {"terraform": {"resource_changes": []}, "cloudformation": null}
}
