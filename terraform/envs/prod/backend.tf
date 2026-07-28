# Remote state for the prod environment.
# Deliberately points at a separate bucket and lock table from dev so a
# mistake in one environment can never touch the other's state.
terraform {
  backend "s3" {
    bucket         = "hotel-booking-infra-tfstate-prod"
    key            = "prod/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "hotel-booking-infra-tf-locks-prod"
    encrypt        = true
  }
}
