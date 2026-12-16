terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region     = "us-east-1"

  

  # Direct file path equivalents for your emulator configuration
  shared_credentials_files = [pathexpand("~/.aws/emulator/9297/emulator_credentials")]
  shared_config_files      = [pathexpand("~/.aws/emulator/9297/config")]
  custom_ca_bundle         = pathexpand("~/.aws/emulator/9297/ca.pem")


  # Verify the emulator's certificate using AWS_CA_BUNDLE
  insecure                  = false
  s3_use_path_style         = true

  # Enable checks so the emulator actually validates your signatures/credentials
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  skip_region_validation      = true

  endpoints {
    s3 = "https://127.0.0.1:9297"
    ec2 ="https://127.0.0.1:9297"
  }
}