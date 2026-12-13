#!/bin/bash
set -u
exec > >(tee /dev/console) 2>&1

bucket='REPLACE_WITH_LAB_BUCKET'
region='us-east-2'
expected='private-s3-gateway-ok'
destination=$(mktemp)

if AWS_RETRY_MODE=standard AWS_MAX_ATTEMPTS=5 aws s3api get-object \
    --bucket "$bucket" --key probe.txt --region "$region" \
    --cli-connect-timeout 5 --cli-read-timeout 10 "$destination" &&
    [ "$(cat "$destination")" = "$expected" ]; then
  echo 'LAB_S3=PASS (downloaded expected object)'
else
  echo 'LAB_S3=FAIL'
fi
rm -f "$destination"

if curl --noproxy '*' -4 -fsS --connect-timeout 4 --max-time 6 \
    -o /dev/null https://1.1.1.1/; then
  echo 'LAB_PUBLIC_HTTPS=UNEXPECTED_SUCCESS'
else
  echo "LAB_PUBLIC_HTTPS=curl_exit_$?"
fi
