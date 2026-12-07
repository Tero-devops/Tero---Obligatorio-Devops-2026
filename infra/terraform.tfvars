vpc_name     = "tero-vpc"
cluster_name = "tero-eks"

azs                       = ["us-east-1a", "us-east-1b"]
public_subnet_cidr_blocks = ["10.0.1.0/24", "10.0.2.0/24"]

private_subnet_cidr_blocks = ["10.0.3.0/24", "10.0.4.0/24"]

kubernetes_version = "1.35"

app_name = "tero-web-app"

alert_emails = [
  "liacolo87@gmail.com",
  "rodriguezzuninop@gmail.com"
]
