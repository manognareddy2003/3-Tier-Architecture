# Use Case 6 — Build AWS cloud infrastructure with Terraform

This branch keeps the shared three-tier claims application and adds a small AWS lab in [`terraform/usecase-6/`](terraform/usecase-6/). The Terraform configuration creates one VPC, two private subnets in different Availability Zones, one ECR repository for a future backend image, and one CloudWatch log group. It also reports the AWS account, Region, and resource IDs as outputs.

This is a foundation exercise. It does not create EKS, RDS, a NAT gateway, or public routes. The application will not run in AWS after this step alone. Keep the exercise in a lab account; review the plan before applying and destroy the temporary resources afterward.

## Map the application to AWS

| Application need | AWS service | This lab |
| --- | --- | --- |
| Network | VPC and private subnets | Created |
| Identity | IAM role or identity used by Terraform | Use an existing lab identity; not created |
| Container registry | ECR | Backend repository created |
| Logs | CloudWatch Logs | Empty log group created |
| Cluster and deployment | EKS, ECS, or another compute service | Planned only |
| Database and storage | RDS and its storage | Planned only |
| DNS, secrets, monitoring | Route 53, Secrets Manager, CloudWatch alarms | Planned only |

## Run the exercise step by step

1. **Prepare a lab account.** Install the [Terraform CLI](https://developer.hashicorp.com/terraform/install) and [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html). Configure an AWS profile for your lab account through your normal AWS sign-in method. Do not put access keys in the Terraform files.
2. **Select this branch and directory.** Run `git switch usecase-6`, then `cd terraform/usecase-6` from the repository root.
3. **Set the lab inputs.** Run `cp terraform.tfvars.example terraform.tfvars`. Edit `terraform.tfvars` to set the AWS Region and a VPC CIDR that does not overlap your existing lab networks. The example file stays in Git; the real `terraform.tfvars` is ignored.
4. **Verify the account.** Run `export AWS_PROFILE=YOUR_LAB_PROFILE` and `aws sts get-caller-identity`. Confirm the returned AWS account is your lab account before continuing.
5. **Format and initialize.** Run `terraform fmt -recursive`, then `terraform init`. The configuration uses local state for this single-user lab. Do not commit state files; configure a shared remote backend before using this with a team.
6. **Validate the code.** Run `terraform fmt -check -recursive` and `terraform validate`. Both should succeed before planning.
7. **Make and inspect a plan.** Run `terraform plan -out=lab.tfplan`, then `terraform show lab.tfplan`. Expect five resources: one VPC, two private subnets, one ECR repository, and one log group. Check the account output, Region, names, CIDRs, and any unexpected changes. Stop if the plan touches resources outside this lab.
8. **Apply only in the lab account.** Run `terraform apply lab.tfplan`. This is the step that creates AWS resources and may incur AWS charges.
9. **Inspect the result.** Run `terraform output`, `terraform state list`, and `aws ec2 describe-vpcs --vpc-ids "$(terraform output -raw vpc_id)"`. In the AWS Console, check the VPC, subnets, ECR repository, and CloudWatch log group. Save screenshots or command output in a local `evidence/` folder if required; it is ignored by Git.
10. **Try one controlled failure.** Run `terraform plan -var='vpc_cidr=10.42.0.0/33'`. The invalid CIDR should produce a validation error before any change. Then run a normal `terraform plan` to confirm the configuration is healthy again.
11. **Clean up.** Run `terraform plan -destroy -out=destroy.tfplan`, inspect it with `terraform show destroy.tfplan`, then run `terraform apply destroy.tfplan`. Verify that `terraform state list` is empty. If you pushed images to ECR, delete those images before destroying the repository.

## Evidence to retain locally

Keep the reviewed plan, apply result, `terraform output`, `terraform state list`, and destroy result in your local `evidence/` folder. Do not commit state, plan files, credentials, or screenshots containing account details. The Terraform code, lock file, and this README are the branch deliverables.
