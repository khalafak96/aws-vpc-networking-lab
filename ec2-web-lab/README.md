# EC2 Web Server and Connectivity Lab

This lab deploys Nginx on one Amazon Linux 2023 EC2 instance in the [VPC networking lab](../README.md). The instance runs in the public subnet in Ohio (`us-east-2`) and uses its existing internet gateway route.

Client IPv4 → internet gateway → EC2 security group → Nginx on TCP 80

## Reproduce the lab

1. Create an EC2 security group in the lab VPC. Allow inbound TCP 80 from your current public IPv4 address as a `/32`. Leave SSH closed.
2. Launch a `t3.micro` with Amazon Linux 2023 in the public subnet. Enable a public IPv4 address for the instance, require IMDSv2, and supply [user-data.sh](user-data.sh) as EC2 user data.
3. Attach an EC2 instance profile whose role has the `AmazonSSMManagedInstanceCore` policy. Wait for the instance to appear online in Systems Manager.
4. Run `curl -i http://INSTANCE_PUBLIC_IPV4/` from the allowed client. In a Session Manager shell, run `curl -4 -fsS -o /dev/null -w 'HTTP %{http_code}\n' https://checkip.amazonaws.com/` to test outbound HTTPS separately.

## Results

| Check | Observed result |
| --- | --- |
| Allowed client → Nginx on TCP 80 | HTTP `200` with the expected lab page. |
| Inbound security group rules | TCP 80 from one IPv4 address. No SSH rule. |
| Instance → Amazon Linux package repository | Cloud-init downloaded repository metadata, and the user-data script installed and started Nginx. |
| Instance → external HTTPS test endpoint | Unverified. Systems Manager Run Command returned `AccessDenied`. |
| Session Manager shell | The instance registered as `Online`. An interactive shell was unverified because the local Session Manager plugin was unavailable. |

When finished with the lab, terminate the instance and remove its dedicated security group and instance profile role if they are no longer needed. The VPC is shared with the original networking lab.

After testing, the instance was terminated and its root volume, security group, and IAM instance profile and role were removed to stop ongoing lab usage.
