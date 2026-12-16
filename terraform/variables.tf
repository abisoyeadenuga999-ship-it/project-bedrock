variable "use_emulator" {
  description = "When true, route Terraform calls to the local AWS Emulator on 127.0.0.1:9297."
  type        = bool
  default     = false
}

variable "aws_region" {
  description = "AWS region for all Project Bedrock resources."
  type        = string
  default     = "us-east-1"
}

variable "github_repo" {
  description = "GitHub owner/repo allowed to assume the bedrock-github-actions OIDC role."
  type        = string
  default     = "abisoyeadenuga999-ship-it/project-bedrock"
}

variable "budget_email" {
  description = "Email address notified when monthly AWS spend exceeds 80% of $20."
  type        = string
  default     = "abisoyeadenuga999@gmail.com"
}
