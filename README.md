# Terraform_modular_dev_prd

A modular Terraform platform for AWS: reusable **modules** (the bricks, see [MODULES.md](MODULES.md)) and thin **root modules** per environment (the builds, in `envs/`).

The builds: one thin root module per environment and stack. Root modules contain
no resource logic. They only say *"use module X at version Y with these settings"*,
using the bricks from [`modules/`](modules), pinned by Git tag.

## Layout: one state per blast-radius unit

```
envs/
├── dev/
│   ├── network/   state: platform-live/dev/network.tfstate   module vpc         v1.0.0
│   ├── ecr/       state: platform-live/dev/ecr.tfstate       module ecr         v1.0.0
│   └── eks/       state: platform-live/dev/eks.tfstate       module eks-cluster v1.1.0  ← dev tries the new version first
└── prod/
    ├── network/   state: platform-live/prod/network.tfstate  module vpc         v1.0.0  (3 AZs, NAT per AZ)
    ├── ecr/       state: platform-live/prod/ecr.tfstate      module ecr         v1.0.0
    └── eks/       state: platform-live/prod/eks.tfstate      module eks-cluster v1.0.0  ← prod stays on the proven version
```

All state lives in S3 bucket `pankaj-terra-state-bucket1`, with S3 native locking (`use_lockfile = true`).

**Why split state?** A bad `apply` in `dev/eks` can only touch the dev cluster. The network, the
registries and all of prod are in other state files that this run never loads. The EKS stack *reads*
the network's outputs through `terraform_remote_state` (read-only); it can never change the network.

## Pipeline

| Trigger | What happens |
| --- | --- |
| Pull request | **plan** dev: network, ecr, eks (plan shown on the run summary) |
| Merge to `main` | **apply** dev: network → eks, ecr in parallel |
| Actions → deploy → Run workflow | plan or apply, dev or prod |
| Actions → destroy → Run workflow | tear down an environment (type `destroy-dev` to confirm) |

Each stack runs as its own job through the reusable [`stack.yml`](.github/workflows/stack.yml):
fmt → init → validate → plan → apply the saved plan.

**Prod approval:** in repo **Settings → Environments → prod**, add yourself as a *required reviewer*.
Prod applies then pause until approved.

## One-time setup

The AWS role `github-actions-terraform` must trust this repo (the name is case-sensitive). In IAM → Roles →
`github-actions-terraform` → Trust relationships, add `repo:pankajinsatyam/Terraform_modular_dev_prd:*` to the
`token.actions.githubusercontent.com:sub` condition (`StringLike`). For example:

```json
"Condition": {
  "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
  "StringLike": {
    "token.actions.githubusercontent.com:sub": [
      "repo:pankajinsatyam/3-tier-app-EKS:*",
      "repo:pankajinsatyam/Terraform_modular_dev_prd:*"
    ]
  }
}
```

## Cost (us-east-1, approximate)

| Environment | Main costs | Approx. per day |
| --- | --- | --- |
| dev | EKS control plane, 1 NAT gateway, 2 × t3.medium SPOT, logs | ~$4–6 |
| prod | EKS control plane, 3 NAT gateways, 3 × t3.medium on-demand, logs | ~$10–12 |

**Run the destroy workflow when you finish practising.**

## Try the versioning story

1. Look at `envs/dev/eks/main.tf`: it uses `eks-cluster-v1.1.0` with add-ons.
2. `envs/prod/eks/main.tf` still pins `eks-cluster-v1.0.0`.
3. To promote: change prod's `ref=eks-cluster-v1.0.0` to `v1.1.0`, open a PR, read the plan, merge,
   then run **deploy** for prod with action `apply`.
