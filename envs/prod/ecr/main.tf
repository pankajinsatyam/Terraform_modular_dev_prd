# ROOT MODULE: prod container registries.
# Independent of the network, so it has its own state and can change on its own.
module "ecr" {
  source = "git::https://github.com/pankajinsatyam/Terraform_modular_dev_prd.git//modules/ecr?ref=ecr-v1.0.0"

  name_prefix  = "plat-prod"
  repositories = ["backend", "frontend"]

  # prod: never delete a repository that still holds images
  force_delete = false

  tags = {
    owner = "platform-team"
  }
}
