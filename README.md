# AWS VPC Networking Lab

This lab designs an AWS Virtual Private Cloud (VPC) with a public subnet and an isolated private subnet. The examples below trace expected IPv4 traffic for the proposed design.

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

Design documented. AWS deployment and connectivity tests are pending.
