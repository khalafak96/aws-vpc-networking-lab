#!/bin/bash
set -euo pipefail

dnf install -y nginx
printf '%s\n' '<!doctype html><html lang="en"><meta charset="utf-8"><title>AWS EC2 Web Server Lab</title><h1>AWS EC2 Web Server Lab</h1></html>' > /usr/share/nginx/html/index.html
systemctl enable --now nginx
