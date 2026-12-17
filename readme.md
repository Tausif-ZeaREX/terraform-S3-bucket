# AWS 3-Tier Auto Scaling & CI/CD (Local `aws-emulator` + Terraform Guide)

This repository provisions and validates a **3-Tier Highly Available, Auto Scaling, and CI/CD-enabled AWS Architecture** using Terraform and the local **`aws-emulator`** (`https://127.0.0.1:9297`).

---

## 1. Local `aws-emulator` Environment Setup

Before running `aws` CLI or `terraform` commands, ensure `aws-emulator` is running (default port `9297`) and export its generated credentials, TLS CA bundle, and endpoint settings in your active shell session.

### Verify Emulator Health

```bash
curl -i --cacert "$HOME/.aws/emulator/9297/ca.pem" https://127.0.0.1:9297/__admin/health
```

### Export Environment Variables

Run the following block in every terminal session where you execute AWS CLI or Terraform commands:

```bash
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE

export AWS_ENDPOINT_URL="https://127.0.0.1:9297"
export AWS_SHARED_CREDENTIALS_FILE="$HOME/.aws/emulator/9297/emulator_credentials"
export AWS_CONFIG_FILE="$HOME/.aws/emulator/9297/config"
export AWS_CA_BUNDLE="$HOME/.aws/emulator/9297/ca.pem"
export AWS_EC2_METADATA_DISABLED="true"
export AWS_DISABLE_HOST_PREFIX_INJECTION="true"
export AWS_REGION="us-east-1"
export AWS_DEFAULT_REGION="us-east-1"
```

### Confirm Active Emulator Identity

```bash
aws sts get-caller-identity
```

Expected output confirms you are authenticated against the local emulator (`Account: "000000000000"`):

```json
{
    "UserId": "AIDAH5I7GEMO7ADXNFAZU",
    "Account": "000000000000",
    "Arn": "arn:aws:iam::000000000000:user/emulator"
}
```

---

## 2. Terraform Deployment Workflow

1. Navigate to your Terraform directory (`Part 1` or `Part 2`).
2. Initialize and apply the configuration:

```bash
terraform init -reconfigure
terraform plan
terraform apply -auto-approve
```

> **Note:** Do not hardcode `access_key` or `secret_key` inside `provider.tf`. Leaving them unset allows Terraform to sign SigV4 requests with `$AWS_SHARED_CREDENTIALS_FILE` (`emulator_credentials`).

---

## 3. Inspecting Provisioned Resources via AWS CLI (`--query` & `--output table`)

AWS CLI queries operate per service command. With the `aws-emulator` environment variables exported above, run these commands to inspect your infrastructure in clean table format without JSON pagers.

### Core Compute, Network & IAM Tables

```bash
# IAM Users
aws iam list-users \
  --query 'Users[].{UserName:UserName,UserId:UserId,Arn:Arn}' \
  --output table

# VPCs
aws ec2 describe-vpcs \
  --query 'Vpcs[].{VpcId:VpcId,CidrBlock:CidrBlock,IsDefault:IsDefault,Name:Tags[?Key==`Name`].Value|[0]}' \
  --output table

# Subnets
aws ec2 describe-subnets \
  --query 'Subnets[].{SubnetId:SubnetId,VpcId:VpcId,AZ:AvailabilityZone,Cidr:CidrBlock,AutoPubIp:MapPublicIpOnLaunch,Name:Tags[?Key==`Name`].Value|[0]}' \
  --output table

# Route Tables
aws ec2 describe-route-tables \
  --query 'RouteTables[].{RouteTableId:RouteTableId,VpcId:VpcId,Name:Tags[?Key==`Name`].Value|[0],Subnets:Associations[].SubnetId|[0],Routes:Routes[].{Dst:DestinationCidrBlock,Gw:GatewayId,Nat:NatGatewayId}}' \
  --output table

# Security Groups
aws ec2 describe-security-groups \
  --query 'SecurityGroups[].{GroupId:GroupId,GroupName:GroupName,VpcId:VpcId}' \
  --output table

# EC2 Instances
aws ec2 describe-instances \
  --query 'Reservations[].Instances[].{InstanceId:InstanceId,Type:InstanceType,State:State.Name,PrivateIp:PrivateIpAddress,PublicIp:PublicIpAddress,Name:Tags[?Key==`Name`].Value|[0]}' \
  --output table
```

### Load Balancing, Auto Scaling & CI/CD Tables

```bash
# Application Load Balancers
aws elbv2 describe-load-balancers \
  --query 'LoadBalancers[].{Name:LoadBalancerName,Scheme:Scheme,Type:Type,State:State.Code}' \
  --output table

# Target Groups
aws elbv2 describe-target-groups \
  --query 'TargetGroups[].{Name:TargetGroupName,Port:Port,Protocol:Protocol,Path:HealthCheckPath}' \
  --output table

# Auto Scaling Groups
aws autoscaling describe-auto-scaling-groups \
  --query 'AutoScalingGroups[].{Name:AutoScalingGroupName,Min:MinSize,Desired:DesiredCapacity,Max:MaxSize,HealthType:HealthCheckType}' \
  --output table

# S3 Artifact Buckets
aws s3api list-buckets \
  --query 'Buckets[].{Name:Name,CreationDate:CreationDate}' \
  --output table

# CodePipeline Pipelines
aws codepipeline list-pipelines \
  --query 'pipelines[].{Name:name,Version:version}' \
  --output table
```

---

## 4. Important `aws-emulator` Notes

* **Ephemeral 2In-Memory State:** `aws-emulator` stores all state in memory per instance. Restarting the emulator clears created resources and generates a new `emulator_credentials` key pair and `ca.pem` certificate.
* **Shell Session Scope:** Always re-run the `export` block if you open a new terminal tab or restart `aws-emulator`.
* **Service Fidelity:** In `aws-emulator`, some services or sub-operations may return empty lists if not created yet or if unsupported by the emulator's in-memory control-plane fidelity.



# Terraform & Local Emulator `.gitignore` Guide

This repository uses a `.gitignore` file to keep large provider binaries, Terraform state files, local plans/variables, and local TLS/emulator credentials out of Git history.

## What Gets Ignored

* **Provider cache (`.terraform/`):** Prevents committing multi-hundred-megabyte provider binaries and plugin caches.
* **State files (`*.tfstate*`):** Keeps local or environment state files out of version control.
* **Variables & plans (`*.tfvars*`, `*tfplan*`):** Avoids committing sensitive variable values or binary plan outputs.
* **Local overrides & CLI configs (`*override.tf*`, `.terraformrc`, `terraform.rc`):** Keeps machine-specific overrides and CLI settings local.
* **TLS & emulator credentials (`*.pem`, `*.p12`, `emulator_credentials`):** Protects local certificates and generated emulator credentials.

## Copy-Paste `.gitignore`

```gitignore
# Local .terraform directories
**/.terraform/*

# .tfstate files
*.tfstate
*.tfstate.*

# Crash log files
crash.log
crash.*.log

# Exclude all .tfvars files, which can contain sensitive data
*.tfvars
*.tfvars.json

# Ignore override files as they are usually used to override resources locally
override.tf
override.tf.json
*_override.tf
*_override.tf.json

# Include override files you do wish to add to version control using negated pattern
# !example_override.tf

# Include tfplan files to ignore the plan output of command: terraform plan -out=tfplan
*tfplan*

# Ignore CLI configuration files
.terraformrc
terraform.rc

# Ignore generated TLS/emulator credential artifacts if stored in the repo
*.pem
*.p12
emulator_credentials

```