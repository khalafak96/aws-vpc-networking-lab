# IAM Roles and Policies Lab

This lab demonstrates least-privilege authorization for VPC inventory. A dedicated IAM role is intended for an EC2 service principal. Its inline policy allows VPC inventory reads and explicitly denies deleting VPCs. The IAM Policy Simulator evaluates permissions without executing the requested EC2 operations.

```mermaid
flowchart LR
    EC2["EC2 service principal"] -->|Trust policy| Role["IAM role"]
    Role --> Policy["VPC inventory permissions"]
    Policy --> Eval["IAM Policy Simulator"]
    Org["Project organizational policies"] --> Eval
    Eval --> Allow["DescribeVpcs: allowed"]
    Eval --> Implicit["DescribeSubnets: implicit deny"]
    Eval --> Explicit["DeleteVpc: explicit deny"]
```

## Reproduce the lab

In AWS CloudShell, clone the repository and navigate to this directory.

```bash
aws accessanalyzer validate-policy --region us-east-2 \
  --policy-type RESOURCE_POLICY \
  --validate-policy-resource-type AWS::IAM::AssumeRolePolicyDocument \
  --policy-document file://trust-policy.json

aws accessanalyzer validate-policy --region us-east-2 \
  --policy-type IDENTITY_POLICY \
  --policy-document file://permissions-policy.json

aws iam create-role --role-name vpc-lab-inventory-reader \
  --assume-role-policy-document file://trust-policy.json

aws iam put-role-policy --role-name vpc-lab-inventory-reader \
  --policy-name VpcInventoryOnly \
  --policy-document file://permissions-policy.json
```

The permission policy uses wildcard resource scope because `ec2:DescribeVpcs` does not support resource-level authorization. The explicit deny also applies to every VPC.

Run the simulator against the attached role and supply the selected Region as request context.

```bash
account_id=$(aws sts get-caller-identity --query Account --output text)

aws iam simulate-principal-policy \
  --policy-source-arn "arn:aws:iam::${account_id}:role/vpc-lab-inventory-reader" \
  --action-names ec2:DescribeVpcs ec2:DescribeSubnets ec2:DeleteVpc \
  --resource-arns '*' \
  --context-entries ContextKeyName=aws:RequestedRegion,ContextKeyValues=us-east-2,ContextKeyType=string \
  --query 'EvaluationResults[].[EvalActionName,EvalDecision,OrganizationsDecisionDetail.AllowedByOrganizations]' \
  --output table
```

## Verified results

Both policy documents passed IAM Access Analyzer's basic validation with zero findings. AWS confirmed that the inline policy was attached to the role and that the role had no instance profile.

| Simulated action | Decision | Allowed by Organizations |
| --- | --- | --- |
| `ec2:DescribeVpcs` | `allowed` | True |
| `ec2:DescribeSubnets` | `implicitDeny` | True |
| `ec2:DeleteVpc` | `explicitDeny` | True |

The first principal simulation without the requested Region returned an explicit denial for all three actions. Its organization decision detail was false. Providing `aws:RequestedRegion=us-east-2` produced the results above. A separate custom-policy simulation also returned the expected three decisions.

The simulation evaluates policies and provided request context. Actual EC2 API operations were not performed under the role.

## Cost and cleanup

The lab uses IAM and basic Access Analyzer policy validation, which incurs no additional charge. No EC2 instance, S3 bucket, or paid analyzer was provisioned. The dedicated IAM role can be removed when finished.

```bash
aws iam delete-role-policy --role-name vpc-lab-inventory-reader \
  --policy-name VpcInventoryOnly
aws iam delete-role --role-name vpc-lab-inventory-reader
```

References: [IAM Policy Simulator](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_testing-policies.html), [basic policy validation](https://docs.aws.amazon.com/IAM/latest/UserGuide/access-analyzer-reference-policy-checks.html).
