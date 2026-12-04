variable "name" {
  description = "Nombre de la instancia RDS"
  type        = string
}

variable "vpc_id" {
  description = "VPC donde se ubicará RDS"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas disponibles para RDS"
  type        = list(string)
}

variable "client_security_group_id" {
  description = "Security Group de los pods que accederán a PostgreSQL"
  type        = string
}