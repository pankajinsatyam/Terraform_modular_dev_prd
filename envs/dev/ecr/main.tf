# ROOT MODULE: dev container registries.
# Independent of the network, so it has its own state and can change on its own.
module "ecr" {
  source = "git::https://github.com/pankajinsatyam/Terraform_modular_dev_prd.git//modules/ecr?ref=ecr-v1.0.0"

  name_prefix  = "plat-dev"
  repositories = ["backend", "frontend"]

  # dev: allow destroy even if images exist
  force_delete = true

  tags = {
    owner = "platform-team"
  }
}
