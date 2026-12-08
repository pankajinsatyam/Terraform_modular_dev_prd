# Repository URLs to use in 'docker push'
output "repository_urls" {
  value = module.ecr.repository_urls
}
