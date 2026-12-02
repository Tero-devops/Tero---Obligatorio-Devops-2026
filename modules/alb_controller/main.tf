# AWS Load Balancer Controller corriendo en Fargate.
#
# En AWS Academy no se pueden crear roles IAM ni usar IRSA/Pod Identity,
# y en Fargate no hay IMDS para heredar el rol del nodo. Por eso el
# controlador toma credenciales de un Secret (credenciales de la sesión
# del Learner Lab) que se crea/refresca fuera de Terraform para que no
# queden en el state:
#
#   kubectl -n kube-system create secret generic aws-lab-credentials \
#     --from-literal=AWS_ACCESS_KEY_ID=... \
#     --from-literal=AWS_SECRET_ACCESS_KEY=... \
#     --from-literal=AWS_SESSION_TOKEN=... \
#     --dry-run=client -o yaml | kubectl apply -f -
#   kubectl -n kube-system rollout restart deployment/aws-load-balancer-controller
resource "helm_release" "this" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = var.chart_version
  namespace  = "kube-system"

  # Sin credenciales el pod no queda Ready; no bloquear el apply.
  wait = false

  set {
    name  = "clusterName"
    value = var.cluster_name
  }

  # Sin IMDS el controlador no puede descubrir región ni VPC por sí mismo.
  set {
    name  = "region"
    value = var.aws_region
  }

  set {
    name  = "vpcId"
    value = var.vpc_id
  }

  set {
    name  = "replicaCount"
    value = "1"
  }

  # Shield/WAF no están permitidos en AWS Academy: evitar errores de AccessDenied.
  dynamic "set" {
    for_each = ["enableShield", "enableWaf", "enableWafv2"]
    content {
      name  = set.value
      value = "false"
    }
  }

  set {
    name  = "envFrom[0].secretRef.name"
    value = var.credentials_secret_name
  }

  set {
    name  = "envFrom[0].secretRef.optional"
    value = "true"
  }
}
