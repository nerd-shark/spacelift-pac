# spacelift-pac

Policy-as-code samples for [Spacelift](https://spacelift.io), with one tag rule per IaC vendor, cross-vendor guardrails, run-level approval policies, and the Terraform that manages all of it as Spacelift resources. Every policy ships with `opa test` cases, and the Terraform tag rule is also tested against a real `terraform plan` JSON.

Companion code for the article *You Don't Have Policy-as-Code. You Have Policy-in-Pipelines.* (link coming soon).

## Why one rule per vendor

Spacelift hands each plan policy a vendor-specific input block. Terraform and OpenTofu plans arrive under `input.terraform`, Terragrunt under `input.terragrunt` keyed by project, Pulumi under `input.pulumi.steps` and CloudFormation under `input.cloudformation.changes`. A Terraform-shaped rule attached to a Pulumi stack reads `null`, matches nothing and passes. Attaching a policy everywhere with `autoattach:*` only guarantees it gets evaluated, so this library writes the tag rule once per vendor it can read and adds `tag-coverage-warning` to flag the stacks none of them can.

Policies that only need to know *what* changes (deletions, drift) read `input.spacelift.run.changes`, the vendor-neutral change list, and work across vendors.

## The policies

| Policy | Spacelift type | Vendors | Attached by | What it does |
|---|---|---|---|---|
| [require-tags-terraform](policies/plan/require-tags-terraform.rego) | PLAN | Terraform, OpenTofu | `autoattach:*` | New resources need `team`, `environment` and `cost-center` tags. Fails pull request runs, warns on tracked runs. |
| [require-tags-terragrunt](policies/plan/require-tags-terragrunt.rego) | PLAN | Terragrunt | `autoattach:*` | The same rule, checked per Terragrunt project. |
| [require-tags-pulumi](policies/plan/require-tags-pulumi.rego) | PLAN | Pulumi | `autoattach:*` | The same rule against `pulumi preview` steps, with a list of types that must carry tags. |
| [tag-coverage-warning](policies/plan/tag-coverage-warning.rego) | PLAN | All | `autoattach:*` | Warns on stacks no tag rule here reads: CloudFormation, Kubernetes, Ansible. |
| [drift-reconciliation-review](policies/plan/drift-reconciliation-review.rego) | PLAN | All | `autoattach:*` | Drift runs that would change resources stop for a human, in case a manual fix belongs in code. |
| [protect-stateful-resources](policies/plan/protect-stateful-resources.rego) | PLAN | All | `autoattach:production` | Blocks deleting databases, buckets and file systems unless the stack has an unexpired exception label. |
| [cloudformation-replacement-review](policies/plan/cloudformation-replacement-review.rego) | PLAN | CloudFormation | `autoattach:production` | Replacements and deletions in the change set stop for review. |
| [kubernetes-deletion-review](policies/plan/kubernetes-deletion-review.rego) | PLAN | Kubernetes | `autoattach:production` | Objects the run would prune from the cluster stop for review. |
| [production-two-reviewers](policies/approval/production-two-reviewers.rego) | APPROVAL | All | `autoattach:production` | Production applies and tasks need two approvals, no rejections, and not the run's creator. |
| [role-based-approval](policies/approval/role-based-approval.rego) | APPROVAL | All | `autoattach:pci` | A Director alone, or DevOps and Security together, from someone other than the run's creator. |

In Spacelift a `warn` prints a yellow line, and on an autodeploy stack it also stops a tracked run for review. That is how the review policies above pause a run, and how a plan policy can force a run into the unconfirmed state where an approval policy gets a say.

## Layout

```
policies/
  plan/                  plan policies, each with a _test.rego beside it
  approval/              approval policies, each with a _test.rego beside it
testdata/
  terraform_aws_plan/    a real `terraform show -json` plan, loaded as data.terraform_aws_plan
examples/
  terraform-aws/         the Terraform that produced that plan (plans without AWS access)
spacelift/               Terraform that creates every policy in Spacelift, plus optional example stacks
scripts/test.ps1         runs the same checks as CI on Windows
.github/workflows/       CI: opa check, opa test, terraform fmt and validate
```

## Run the tests

Every policy uses `package spacelift`, as Spacelift requires, so each policy is tested on its own together with its test file. Loading them all at once would merge their rules into one package.

```sh
# one policy
opa test policies/plan/require-tags-terraform.rego policies/plan/require-tags-terraform_test.rego testdata

# all of them, the way CI does
for test in $(find policies -name '*_test.rego'); do
  opa test "$test" "${test%_test.rego}.rego" testdata || exit 1
done
```

On Windows, `./scripts/test.ps1` runs the policy checks and tests plus `terraform fmt` and `validate`. Pass `-Opa` with a path if `opa` isn't on your `PATH`.

## Deploy through Spacelift

1. Create one stack by hand that points at this repository with project root `spacelift`. Give it the Space admin role on the space it manages (root for organization-wide baselines) so it can create policies, and label it `production`. That label puts the policy library itself under the two-reviewer approval policy: the stack that writes the rules for every other stack is the most sensitive one you have.
2. Trigger a run. It creates the ten policies with `engine_type = "REGO_V1"` and their `autoattach` labels. No policy is attached to a stack by hand.
3. Label your stacks. `production` picks up the stateful-resource, review and two-reviewer policies; `pci` picks up role-based approval. The `autoattach:*` policies reach every stack in the space and in the spaces that inherit from it, including stacks created later.
4. To see the labels at work before touching real stacks, set `create_example_stacks = true`. That creates one stack per vendor (Terraform, OpenTofu, Terragrunt, Pulumi, CloudFormation, Kubernetes) pointing at `var.example_repository`.

Two provider settings catch people out. `type = "PLAN"` replaces `TERRAFORM_PLAN`, which the provider has deprecated, and `engine_type` defaults to `REGO_V0`, under which the `if` and `contains` keywords in these policies won't parse.

## Rolling out a tag rule

The tag rules start in rollout mode: pull request runs fail, tracked runs only warn. Run that way for a sprint or two, fix what the warnings show, then remove `proposed` from the `deny` rule and delete the `warn` rule. A rule that fails tracked runs on day one collects exceptions fast, and rushed exceptions tend to end up with no owner and no expiry date.

The `sample` rules capture violating evaluations for the Spacelift policy workbench, which lets account admins replay real inputs against an edited policy. `opa test` stays the gate.

## Exceptions that expire

`protect-stateful-resources` allows a deletion only when the stack carries a label like `exception:stateful-delete:2026-12-31`. The exception lasts until the end of that day (UTC), the deletion still prints a warning naming it, and the label's change history in Spacelift records who granted it. Once the date passes, the policy blocks again without anyone remembering to remove the label.

## Known limits

- **CloudFormation tags.** AWS only includes property values in a change set (`ResourceChange.AfterContext`) when it is described with `IncludePropertyValues`, and Spacelift's docs don't say whether its plan input carries them. Check a sampled CloudFormation run in the policy workbench for `AfterContext` before writing a tag rule against it. Until then, check templates with [cfn-guard](https://github.com/aws-cloudformation/cloudformation-guard) in CI, or set stack-level tags, which CloudFormation propagates to supported resources.
- **Pulumi type list.** Pulumi only sends the inputs a program set, so an untagged resource has no `tags` key at all. The rule checks every resource that set tags plus the types listed in `must_tag`; extend that list for your estate.
- **Kubernetes vendor name.** `kubernetes-deletion-review` matches `entity_vendor` case-insensitively against `kubernetes`. Confirm the value against a sampled run in the policy workbench before relying on it.
- **Sanitized values.** Spacelift hashes string values in plan inputs. These policies compare keys and enum fields only; to compare a value with a literal, wrap the literal in the `sanitized()` helper.
- **The bypass paths.** Every policy here sees Spacelift runs and nothing else. Console changes, local applies with long-lived keys and CI jobs holding their own cloud credentials go around them, so keep cloud credentials in Spacelift's cloud integrations and let drift detection catch what slips past.

## Sources

- [Plan policy](https://docs.spacelift.io/concepts/policy/terraform-plan-policy): input schema, vendor blocks, `deny` and `warn`, sanitization
- [Approval policy](https://docs.spacelift.io/concepts/policy/approval-policy): `approve`, `reject` and Undecided
- [Policies overview](https://docs.spacelift.io/concepts/policy): `autoattach` labels, sampling, the workbench
- [Pulumi on Spacelift](https://docs.spacelift.io/vendors/pulumi/): the `input.pulumi.steps` schema
- [AWS CloudFormation Change](https://docs.aws.amazon.com/AWSCloudFormation/latest/APIReference/API_Change.html): the change set shape behind `input.cloudformation.changes`
- [spacelift_policy](https://github.com/spacelift-io/terraform-provider-spacelift/blob/main/docs/resources/policy.md) and [spacelift_stack](https://github.com/spacelift-io/terraform-provider-spacelift/blob/main/docs/resources/stack.md) in the Terraform provider
- [Spacelift policy example library](https://github.com/spacelift-io/spacelift-policies-example-library): the test-beside-the-policy layout this repo follows; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)

## License

[MIT](LICENSE). Two approval policies are adapted from Spacelift's MIT-licensed example library; their notice is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
