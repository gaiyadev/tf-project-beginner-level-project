# AWS VPC and EC2 with Terraform

A beginner project that provisions an AWS network and a web server entirely through Terraform.

![Architecture: users reach an EC2 instance in a public subnet through the internet, an Internet Gateway and a security group](images/architecture.jpg)

The diagram shows the public request path. The project also creates a private subnet and the route tables, shown below.

```mermaid
flowchart LR
  U[Users] <--> I((Internet)) <--> IGW[Internet Gateway]
  subgraph VPC["VPC 10.0.0.0/16"]
    subgraph PUB["Public subnet 10.0.1.0/24"]
      EC2["EC2 + nginx<br/>web security group"]
    end
    subgraph PRIV["Private subnet 10.0.2.0/24"]
      NONE["No instances<br/>private security group ready"]
    end
  end
  IGW <--> EC2
```

## What gets created

| Resource | Purpose |
| --- | --- |
| VPC | Isolated network (`10.0.0.0/16`) |
| Public subnet | Holds the web server; instances get a public IP |
| Private subnet | No route to the internet |
| Internet Gateway | Connects the VPC to the internet |
| Public route table | Sends `0.0.0.0/0` to the Internet Gateway |
| Private route table | Local VPC traffic only |
| Web security group | HTTP (80) from anywhere, SSH (22) from your IP only |
| Private security group | SSH from the web security group only |
| Key pair | Your SSH public key |
| EC2 instance | Amazon Linux 2023 running nginx |

There is no NAT Gateway, to avoid its hourly charge, so the private subnet cannot reach the internet.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.10 or later
- [AWS CLI](https://aws.amazon.com/cli/) with credentials configured (`aws configure`)
- An SSH key pair. To create one: `ssh-keygen -t ed25519`

## Remote state

State is stored in S3, not on your machine. The backend is set in `versions.tf`:

| Setting | Value |
| --- | --- |
| Bucket | `tf-generic-state-bucket` (us-east-2) |
| Key | `tf-beginner-project/terraform.tfstate` |
| Locking | S3 lock file (`use_lockfile`), no DynamoDB table needed |

The bucket must exist before `terraform init`; this project does not create it. S3 bucket names are globally unique, so to run this in your own account, change `bucket` and `region` to a bucket you own. Turning on bucket versioning lets you recover earlier state.

## Usage

```bash
# Set ssh_allowed_cidr to your public IP followed by /32:
#   curl https://checkip.amazonaws.com
cp terraform.tfvars.example terraform.tfvars

terraform init               # download providers, connect to the backend
terraform fmt -check         # check formatting
terraform validate           # check the configuration
terraform plan -out=tfplan   # preview changes
terraform apply tfplan       # create the infrastructure
```

## Verify

Give the instance a minute or two to finish booting, then:

```bash
terraform output
curl "$(terraform output -raw website_url)"
eval "$(terraform output -raw ssh_command)"
```

## Clean up

```bash
terraform destroy
```

Run this when you are done. The instance, its disk and its public IPv4 address can incur charges, depending on your account's free tier.

## Files

| File | Contents |
| --- | --- |
| `versions.tf` | Terraform and provider version constraints |
| `providers.tf` | AWS provider and default tags |
| `variables.tf` | Input variables |
| `data.tf` | Data sources: availability zones and AMI |
| `network.tf` | VPC, subnets, gateway, route tables |
| `security.tf` | Security groups and rules |
| `compute.tf` | Key pair and EC2 instance |
| `outputs.tf` | Values printed after apply |

## Terraform concepts

- **Providers** are plugins that talk to an API. This project uses `aws`.
- **Resources** are the things Terraform creates and manages, such as `aws_vpc.main`.
- **Variables** make the configuration reusable; **outputs** expose results.
- **Data sources** read existing information without creating anything.
- **State** (`terraform.tfstate`, kept in S3 here) maps your configuration to real resources. Explore it with `terraform state list` and `terraform state show aws_instance.web`. It can hold sensitive values, so restrict access to the bucket and never commit state to Git. Do not edit it by hand.
- **Lifecycle:** `init` → `plan` → `apply` → `destroy`.

`.terraform.lock.hcl` records the exact provider versions; commit it.

## Troubleshooting

- **SSH times out:** your public IP probably changed. Update `ssh_allowed_cidr` in `terraform.tfvars`, then run `terraform apply`.
- **Website not loading:** wait for first boot, and use `http://`, not `https://`. Boot logs are in `/var/log/cloud-init-output.log` on the instance.
