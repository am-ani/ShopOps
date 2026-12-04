variable "region" {
  type    = string
  default = "us-east-1"
}

variable "eks_version" {
  description = "NO DEFAULT on purpose: use a version in STANDARD_SUPPORT (see docs/shopops/RUNBOOK.md). The PDF says 1.30, which AWS no longer offers in standard support."
  type        = string
}

variable "my_ip_cidr" {
  description = "Your public IP in CIDR form, e.g. 41.200.1.2/32 (Jenkins UI + SSH)"
  type        = string
}

variable "key_name" {
  description = "Existing EC2 key pair name (optional, empty = no SSH key)"
  type        = string
  default     = ""
}
