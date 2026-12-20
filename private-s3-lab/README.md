# Private S3 Access Lab

An EC2 probe in the private subnet of the [VPC networking lab](../README.md) reads a test object from Amazon S3 through a gateway endpoint in Ohio (`us-east-2`). The private route table has the VPC local route and an S3 prefix-list route. It has no default route.

```mermaid
flowchart LR
    subgraph VPC["Lab VPC"]
        Probe["EC2 probe in private subnet"] --> Route["Private route table"]
        Route -->|S3 prefix list| Endpoint["S3 gateway endpoint"]
    end
    Endpoint --> Object["Private S3 bucket · probe.txt"]
```

## Reproduce the lab

1. Create an S3 bucket in `us-east-2` with Block Public Access enabled. Create the test file with `printf 'private-s3-gateway-ok\n' > probe.txt` and upload it as `probe.txt`.
2. Create an S3 **gateway** endpoint and associate it with the private subnet's route table. Limit the endpoint policy to `s3:GetObject` on the test object's ARN.
3. Add a bucket policy that explicitly denies `s3:GetObject` on the test object when `aws:SourceVpce` differs from the endpoint ID. Give the EC2 probe role only `s3:GetObject` on that object.
4. Launch a temporary Amazon Linux 2023 probe in the private subnet with that role, no public IPv4 address, and a security group with no inbound rules. Replace `REPLACE_WITH_LAB_BUCKET` in [probe.sh](probe.sh) and supply the script as EC2 user data.
5. Read the EC2 console output for the S3 download and public HTTPS results. From outside the VPC, use credentials that would otherwise allow `s3:GetObject` and confirm that the bucket policy explicitly denies the download.

## Live results

Verified December 13, 2026.

| Test | Observed result |
| --- | --- |
| Private subnet → S3 test object | The probe downloaded `probe.txt` and verified its contents. |
| Private subnet → public HTTPS at `1.1.1.1:443` | The connection timed out with curl exit code `28`. |
| Download from outside the VPC | S3 returned `AccessDenied` and identified the explicit bucket policy denial. |
| Private subnet route table | The S3 prefix-list route pointed to the available gateway endpoint. The table had no default route. |

## Cost and cleanup

The gateway endpoint has no additional hourly charge. The temporary EC2 probe, S3 requests, and S3 storage are usage that can consume Free plan credits. Terminate the probe after collecting its output. Remove the lab endpoint, bucket and object, and dedicated IAM and security group resources when the lab is no longer needed.

After testing, the temporary probes were terminated, and the endpoint, test object, bucket, security group, and IAM instance profile and role were removed.
