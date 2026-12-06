import os
import boto3

ecr = boto3.client("ecr")
sns = boto3.client("sns")

SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]
ECR_REPO_NAME = os.environ["ECR_REPO_NAME"]
SERVICES = os.environ["SERVICES"].split(",")

def get_latest_images_by_service(repo_name, services):
    paginator = ecr.get_paginator("describe_images")
    all_images = []
    for page in paginator.paginate(repositoryName=repo_name, filter={"tagStatus": "TAGGED"}):
        all_images.extend(page.get("imageDetails", []))

    latest_per_service = {}
    for svc in services:
        prefix = f"{svc}-"
        matching = [
            img for img in all_images
            if any(tag.startswith(prefix) for tag in img.get("imageTags", []))
        ]
        if matching:
            latest_per_service[svc] = sorted(
                matching, key=lambda x: x["imagePushedAt"], reverse=True
            )[0]
    return latest_per_service

def lambda_handler(event, context):
    # Caso 1: Cron diario -> Re-escanea la última imagen de cada uno de los 6 microservicios
    if event.get("action") == "RESCAN_ALL":
        latest_images = get_latest_images_by_service(ECR_REPO_NAME, SERVICES)
        rescanned = []

        for svc, img in latest_images.items():
            tag = img["imageTags"][0]
            try:
                ecr.start_image_scan(
                    repositoryName=ECR_REPO_NAME,
                    imageId={"imageDigest": img["imageDigest"]}
                )
                rescanned.append(tag)
                print(f"Re-escaneo iniciado para {svc} ({tag})")
            except ecr.exceptions.LimitExceededException:
                print(f"Límite de 24h alcanzado para {svc} ({tag}), omitiendo.")

        return {"status": "rescan_triggered", "rescanned": rescanned}

    # Caso 2: Evento 'ECR Image Scan' completado -> Evalúa vulnerabilidades
    detail = event.get("detail", {})
    repo_name = detail.get("repository-name")
    image_tags = detail.get("image-tags", ["untagged"])
    findings = detail.get("finding-severity-counts", {})

    critical = findings.get("CRITICAL", 0)
    high = findings.get("HIGH", 0)

    # Identificar a qué microservicio pertenece el tag (ej. "admin-abc123" -> "admin")
    tag_str = ", ".join(image_tags)
    service_name = image_tags[0].split("-")[0] if image_tags and "-" in image_tags[0] else "desconocido"

    if critical > 0 or high > 0:
        message = (
            f"ALERTA DE SEGURIDAD EN ECR (Monitoreo Continuo)\n"
            f"Microservicio afectado: {service_name}\n"
            f"Repositorio: {repo_name}\n"
            f"Tag de imagen: {tag_str}\n"
            f"Vulnerabilidades detectadas -> CRITICAL: {critical} | HIGH: {high}\n\n"
            f"Procedimiento de respuesta:\n"
            f"1. Consultar el detalle del CVE en Amazon ECR -> {repo_name} -> {tag_str}.\n"
            f"2. Actualizar la imagen base (Alpine/Node/Go/Python) o dependencia afectada en ./src/{service_name}.\n"
            f"3. Hacer commit/PR a main para que Trivy valide y GitHub Actions despliegue la imagen limpia en EKS."
        )
        sns.publish(
            TopicArn=SNS_TOPIC_ARN,
            Subject=f"[SEGURIDAD TERO] CVEs en microservicio '{service_name}'",
            Message=message
        )
        print(f"Alerta enviada para {service_name} ({tag_str}): CRITICAL={critical}, HIGH={high}")

    return {"status": "evaluated", "service": service_name, "critical": critical, "high": high}
