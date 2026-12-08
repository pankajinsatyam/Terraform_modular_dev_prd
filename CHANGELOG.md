# Changelog

## eks-cluster-v1.1.0
- Added optional `addons` input to install EKS managed add-ons (vpc-cni, kube-proxy, coredns, eks-pod-identity-agent, ...).
- Added `addon_versions` output.
- Non-breaking: default is `{}`, so callers on v1.0.0 can upgrade without changes.

## vpc-v1.0.0, ecr-v1.0.0, eks-cluster-v1.0.0
- First release.
