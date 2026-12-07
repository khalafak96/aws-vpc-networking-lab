# AWS VPC Networking Lab

This lab builds an AWS Virtual Private Cloud (VPC) with a public subnet and an isolated private subnet. The examples below trace expected IPv4 traffic through the deployed configuration.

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

Verification covered the AWS configuration. Live packet tests are pending.
