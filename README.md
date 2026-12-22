# AWS VPC Networking Lab

This lab builds an AWS Virtual Private Cloud (VPC) with a public subnet and an isolated private subnet. The examples below trace expected IPv4 traffic through the deployed configuration.

The [EC2 Web Server and Connectivity Lab](ec2-web-lab/README.md) adds a workload to the public subnet and verifies inbound HTTP from a client outside the VPC.

The [Private S3 Access Lab](private-s3-lab/README.md) gives the private subnet a route to one S3 test object through a gateway endpoint.

The [VPC Flow Logs Lab](vpc-flow-logs-lab/README.md) captures accepted and rejected network flows and delivers them to Amazon CloudWatch Logs.

The [IAM Roles and Policies Lab](iam-roles-policies-lab/README.md) demonstrates least-privilege VPC inventory access and verifies how IAM and project-level policies affect authorization.

## Network diagram

```mermaid
flowchart LR
    Internet((Internet)) --- IGW[Internet gateway]
    subgraph VPC["VPC 10.0.0.0/16"]
        Public["Public subnet 10.0.1.0/24"]
        Private["Private subnet 10.0.2.0/24"]
        Public <-->|VPC local route| Private
    end
    Public -->|IPv4 default route| IGW
```

## Route tables

| Subnet | Destination | Target |
| --- | --- | --- |
| Public | `10.0.0.0/16` | Local |
| Public | `0.0.0.0/0` | Internet gateway |
| Private | `10.0.0.0/16` | Local |

## Packet walkthrough

1. **Public to private** — A packet from `10.0.1.10` to `10.0.2.10` matches the VPC's local route. It stays inside the VPC, provided the security groups and network ACLs allow the traffic.
2. **Public to internet** — A packet from `10.0.1.10` to `8.8.8.8` matches the public subnet's default route. The instance needs a public IPv4 address and security rules that allow the traffic to use the internet gateway.
3. **Private to internet** — A packet from `10.0.2.10` to `8.8.8.8` has no matching route. The private route table only covers `10.0.0.0/16`, so the packet is dropped.

## Lab status

Deployed in Ohio (`us-east-2`), with both subnets in `us-east-2a`. AWS CLI verification confirmed that both subnets were available, each was explicitly associated with its route table, and all routes shown above were active. Automatic public IPv4 assignment was disabled on both subnets.

## Live connectivity tests

Tested on December 7, 2026, using two temporary AWS CloudShell VPC environments in the same Availability Zone. AWS reported private addresses `10.0.1.27` (public subnet) and `10.0.2.199` (private subnet), with no public IPv4 address on either environment.

| Test | Observed result | Interpretation |
| --- | --- | --- |
| Public subnet → private subnet, TCP 18080 | HTTP `200`, body `vpc-lab-private-ok`, curl exit `0` | A live request and response crossed the subnet boundary. The server log recorded the request from `10.0.1.27`. |
| Private subnet → `1.1.1.1:443` | Connection timed out, curl exit `28` | Consistent with the verified local-only private route table. |
| Public subnet → `1.1.1.1:443` | Connection timed out, curl exit `28` | CloudShell had a private IPv4 address only. The public subnet's default route was verified in AWS. Successful public IPv4 egress remains untested. |

To reproduce the cross-subnet test, open a CloudShell VPC environment in each subnet. Both test environments used the lab VPC's existing default security group. On the private probe, start an HTTP server that serves only a test file:

```bash
mkdir -p /tmp/vpc-probe
printf 'vpc-lab-private-ok\n' > /tmp/vpc-probe/index.html
python3 -m http.server 18080 --bind 0.0.0.0 --directory /tmp/vpc-probe
```

From the public probe, substitute the private probe's current IP address:

```bash
curl --noproxy '*' -4 -fsS --connect-timeout 3 --max-time 5 \
  -w 'HTTP %{http_code}\n' http://10.0.2.199:18080/
```

Run the following from either probe to reproduce the IPv4 egress check:

```bash
curl --noproxy '*' -4 -sS --connect-timeout 3 --max-time 4 \
  -o /dev/null https://1.1.1.1/
echo "curl exit: $?"
```
