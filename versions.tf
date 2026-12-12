terraform {
  required_version = ">= 1.10" # needed for S3 native state locking

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
  }

  # Remote state. Backend blocks cannot use variables.
  backend "s3" {
    bucket       = "tf-generic-state-bucket"
    key          = "tf-beginner-project/terraform.tfstate"
    region       = "us-east-2" # the bucket's region, not the deployment region
    encrypt      = true
    use_lockfile = true
  }
}
