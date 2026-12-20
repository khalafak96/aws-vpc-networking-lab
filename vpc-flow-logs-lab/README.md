# VPC Flow Logs Lab

This lab adds network traffic monitoring to the existing VPC in Ohio (`us-east-2`). It uses the existing EC2 web server to generate traffic and Amazon CloudWatch Logs to inspect accepted and rejected network flows.

```mermaid
flowchart LR
    Client["HTTP client"] --> IGW["Internet gateway"]
    subgraph VPC["Lab VPC"]
        IGW --> SG["EC2 security group"]
        SG -->|Allowed TCP 80| EC2["Nginx web server"]
        SG -.->|Rejected TCP 81| Block["Dropped traffic"]
    end
    VPC -->|Flow records| CW["CloudWatch Logs"]
```

## Configuration

| Setting | Value |
| --- | --- |
| Resource scope | Existing lab VPC |
| Traffic type | All (ACCEPT and REJECT) |
| Maximum aggregation interval | 60 seconds |
| Destination | CloudWatch Logs |
| Log retention | 1 day |

The delivery role trusts the VPC Flow Logs service, scoped to the project and specific flow log. Its write permissions are restricted to the designated log group.

## Reproduce the lab

1. Create a CloudWatch log group named `/aws/vpc/flow-logs/networking-lab` and set its retention to one day.
2. Create a Flow Logs delivery role as described in the [AWS IAM documentation](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-iam-role.html).
3. In the VPC console, create a flow log for the lab VPC. Select all traffic, use CloudWatch Logs as the destination, and select the delivery role and log group.
4. From a client whose IPv4 address is allowed by the web server security group, run `curl -i http://INSTANCE_PUBLIC_IPV4/`. Attempt a connection to TCP port 81 with `curl --connect-timeout 5 http://INSTANCE_PUBLIC_IPV4:81/`. Keep port 81 closed.
5. Allow a few minutes for the aggregated records to arrive, then use CloudWatch Logs Insights to inspect the flows.

### Logs Insights query

```text
fields @timestamp, @message
| parse @message "* * * * * * * * * * * * * *" as version, accountId, interfaceId, srcAddr, dstAddr, srcPort, dstPort, protocol, packets, bytes, startTime, endTime, action, logStatus
| filter protocol = "6" and (dstPort = "80" or dstPort = "81")
| display @timestamp, srcAddr, dstAddr, dstPort, action, logStatus
| sort @timestamp desc
```

## Live results

The flow log reported `ACTIVE` and log delivery reported `SUCCESS`. The HTTP request to port 80 returned status `200`, while the TCP connection attempt to port 81 timed out. The following records were retrieved from the log group and matched to the test client's source address.

| Destination port | Protocol | Packets | Bytes | Action | Log status |
| --- | --- | --- | --- | --- | --- |
| 80 | TCP (6) | 6 | 341 | ACCEPT | OK |
| 81 | TCP (6) | 2 | 104 | REJECT | OK |
| 80 | TCP (6) | 6 | 341 | ACCEPT | OK |

The two accepted records correspond to successful HTTP requests. The rejected record demonstrates that the blocked port was visible in Flow Logs. The temporary HTTP rule for the test client's current address was removed after testing.

## Cost and cleanup

CloudWatch Logs ingestion and storage can use promotional credits on the AWS Free plan. Short retention reduces stored data. Delete the flow log when monitoring is no longer needed to stop new ingestion, then remove its dedicated log group and IAM delivery role if no longer required.

After verification, the flow log, its log group, and its delivery role were deleted to prevent ongoing monitoring usage.
