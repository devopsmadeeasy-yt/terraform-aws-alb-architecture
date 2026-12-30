variable "vpc_id" { type = string }
variable "subnet_ids" { type = list(string) }
variable "client_cidr" { type = string }
variable "target_sg_id" { type = string }

variable "certificate_arn" { type = string }
variable "web_targets" { type = map(string) }
variable "api_targets" { type = map(string) }
