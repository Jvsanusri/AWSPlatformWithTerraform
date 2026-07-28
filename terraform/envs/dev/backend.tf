# Remote state for the dev environment.
# Bucket and lock table are expected to already exist - Terraform does not
# create its own backend. Update the values below to match your AWS account
# before running `terraform init`.
terraform {
  backend "s3" {
    bucket         = "hotel-booking-infra-tfstate-dev"
    key            = "dev/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "hotel-booking-infra-tf-locks-dev"
    encrypt        = true
  }
}
