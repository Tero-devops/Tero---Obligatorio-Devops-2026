import os
import boto3
from botocore.config import Config
from botocore.exceptions import ClientError, ConnectTimeoutError, ReadTimeoutError

SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]
ECR_REPO_NAME = os.environ["ECR_REPO_NAME"]
SERVICES = os.environ["SERVICES"].split(",")

# Cumple regla python:S7618: timeouts explícitos para evitar bloqueos en Lambda
BOTO_CONFIG = Config(connect_timeout=5, read_timeout=10)
ecr = boto3.client("ecr", config=BOTO_CONFIG)
sns = boto3.client("sns", config=BOTO_CONFIG)


def get_latest_images_by_service(repo_name, services):
    paginator = ecr.get_paginator("describe_images")
    all_images = []
    try:
        for page in paginator.paginate(repositoryName=repo_name, filter={"tagStatus": "TAGGED"}):
            all_images.extend(page.get("imageDetails", []))
    except (ClientError, ConnectTimeoutError, ReadTimeoutError) as err:
        print(f"Error consultando imágenes en ECR ({repo_name}): {err}")
        return {}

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
    # Flujo 1: Cron diario -> Fuerza re-escaneo de la última imagen de cada microservicio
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
            except ClientError as err:
                error_code = err.response.get("Error", {}).get("Code", "")
                if error_code == "LimitExceededException":
                    print(f"Límite de 24h alcanzado para {svc} ({tag}), omitiendo.")
                else:
                    print(f"Error de AWS iniciando escaneo para {svc} ({tag}): {err}")
            except (ConnectTimeoutError, ReadTimeoutError) as err:
                print(f"Timeout conectando a ECR para {svc} ({tag}): {err}")

        return {"status": "rescan_triggered", "rescanned": rescanned}

    # Flujo 2: Evento 'ECR Image Scan' completado -> Evalúa severidades CRITICAL y HIGH
    detail = event.get("detail", {})
    repo_name = detail.get("repository-name")
    image_tags = detail.get("image-tags", ["untagged"])
    findings = detail.get("finding-severity-counts", {})

    critical = findings.get("CRITICAL", 0)
    high = findings.get("HIGH", 0)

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
            f"2. Actualizar la imagen base o dependencia afectada en ./src/{service_name}.\n"
            f"3. Hacer commit/PR a main para que Trivy valide y GitHub Actions despliegue la versión parcheada."
        )
        # Cumple regla python:S7619: manejo explícito de ClientError y timeouts
        try:
            sns.publish(
                TopicArn=SNS_TOPIC_ARN,
                Subject=f"[SEGURIDAD TERO] CVEs detectados en '{service_name}'",
                Message=message
            )
            print(f"Alerta enviada para {service_name} ({tag_str}): CRITICAL={critical}, HIGH={high}")
        except (ClientError, ConnectTimeoutError, ReadTimeoutError) as err:
            print(f"Error enviando alerta a SNS para {service_name} ({tag_str}): {err}")
            return {"status": "error", "service": service_name, "detail": str(err)}

    return {"status": "evaluated", "service": service_name, "critical": critical, "high": high}
