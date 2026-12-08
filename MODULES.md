# Modules (the bricks)

The **bricks**: small, versioned Terraform modules with secure defaults built in.
Each module does one job. Teams never copy this code; they *call* a pinned version of it
from the root modules in [`envs/`](envs).

| Module | What it creates | Secure defaults baked in |
| --- | --- | --- |
| [`vpc`](modules/vpc) | VPC, public + private subnets across 2–3 AZs, IGW, NAT, flow logs | Default security group allows nothing, no auto public IPs, flow logs on |
| [`eks-cluster`](modules/eks-cluster) | EKS control plane, managed node group, IAM roles, admin access entries, (v1.1.0+) add-ons | Audit logs on, private API endpoint, access entries (no aws-auth edits), STANDARD support only |
| [`ecr`](modules/ecr) | Private container repositories + lifecycle policy | Immutable tags, scan on push, encryption, old-image cleanup |

## How versioning works

Each release is a Git tag named `<module>-v<semver>`:

| Change | Example | Version bump |
| --- | --- | --- |
| Bug fix, no input/output change | fix a tag | `1.0.0` → `1.0.1` |
| New **optional** input (callers don't have to change) | `addons` added to eks-cluster | `1.0.0` → `1.1.0` |
| Breaking change (rename/remove input, replace resources) | rename `subnet_ids` | `1.x` → `2.0.0` |

Consumers pin a version:

```hcl
module "vpc" {
  source = "git::https://github.com/pankajinsatyam/Terraform_modular_dev_prd.git//modules/vpc?ref=vpc-v1.0.0"
  # ...
}
```

Current releases: `vpc-v1.0.0`, `ecr-v1.0.0`, `eks-cluster-v1.0.0`, `eks-cluster-v1.1.0`.

> **"Private registry":** here, Git tags act as the registry. In a company you would publish the
> same modules to a private registry (Terraform Cloud/Enterprise, Artifactory, or a private GitHub repo).
> Consumers then write `source = "app.terraform.io/<org>/vpc/aws"` and `version = "1.0.0"`.
> The idea is identical.

## Quality gates (CI)

On every pull request, for each module ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)):

1. `terraform fmt -check`: code style
2. `terraform validate`: syntax and types
3. `terraform test`: unit tests in `modules/*/tests/` using a **mock AWS provider** (no AWS account, no cost)
4. Checkov: static security scan (report-only for now)

Release a new version from **Actions → module-release → Run workflow** (pick module + version).
The workflow refuses to overwrite an existing tag, because released versions are immutable.
