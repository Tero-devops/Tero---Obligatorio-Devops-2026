# Tero - Aplicación de ejemplo

Tero es una tienda en línea basada en microservicios. Permite explorar un catálogo de productos por categoría, gestionar un carrito de compras, realizar el checkout y consultar órdenes. Incluye un panel de administración para gestionar productos y ver órdenes.

> Los nombres técnicos (servicios `catalog`, `carts`, `orders`, `checkout`, variables `RETAIL_*`, usuario de base de datos `retail_user`) se mantienen tal como los dejó el equipo de desarrollo original.

## Requisitos previos

- [Docker](https://docs.docker.com/get-docker/) 24+
- [Docker Compose](https://docs.docker.com/compose/install/) v2.20+

## Inicio rápido

# Configuración de credenciales para el entorno local

Para ejecutar Tero localmente, es necesario generar un archivo `.env` en la raíz del repositorio. El siguiente comando genera credenciales aleatorias y restringe los permisos del archivo, evitando sobrescribir una configuración existente:

```bash
(
  umask 077
  set -o noclobber
  cat > .env <<EOF
DB_PASSWORD=$(openssl rand -hex 24)
ADMIN_USERNAME=admin
ADMIN_PASSWORD=$(openssl rand -hex 16)
ADMIN_JWT_SECRET=$(openssl rand -hex 32)
EOF
)
```

El archivo `.env` está excluido del control de versiones mediante `.gitignore`. El archivo `.env.example` documenta las variables requeridas sin exponer sus valores sensibles.

Las credenciales generadas son exclusivamente para el entorno de desarrollo local. En AWS, las credenciales se gestionan mediante GitHub Actions Secrets, AWS Secrets Manager y Kubernetes Secrets.

```bash
docker compose up --build
```

| Servicio | URL                   |
|----------|-----------------------|
| Tienda   | http://localhost:8080 |
| Admin    | http://localhost:8081 |

## Comandos útiles

```bash
# Detener los servicios
docker compose down

# Detener y eliminar volúmenes (resetear base de datos)
docker compose down -v

# Reconstruir un servicio específico
docker compose up --build <servicio>

# Ver logs de un servicio
docker compose logs -f <servicio>
```

---

## Arquitectura de microservicios

```
          ┌──────────────────────────────────────────────────┐
          │               Usuario / Navegador                │
          └────────────────────────┬─────────────────────────┘
                                   │ HTTP
          ┌────────────────────────▼─────────────────────────┐
          │                   UI  :8080                      │
          │            Node.js 22 / Express                  │
          └───────┬──────────┬──────────┬────────────┬───────┘
                  │          │          │            │  HTTP (proxy)
        ┌─────────▼────┐ ┌───▼─────┐ ┌──▼────────┐ ┌▼──────────┐
        │   Catalog    │ │  Cart   │ │ Checkout  │ │  Orders   │
        │    :8080     │ │  :8080  │ │  :8080    │ │  :8080    │
        │  Go / Gin    │ │ Python  │ │ NestJS/TS │ │ Go / Gin  │
        └──────┬───────┘ └────┬────┘ └─────┬─────┘ └─────┬─────┘
               │              │            │  HTTP        │
               │              │            └─────────────►│
               │              │     ┌───────────────┐     │
               │              │     │    Redis 7    │◄────┤
               │              │     └───────────────┘     │
               └──────────────┴───────────────────────────┘
                                          │
        ┌─────────────────────────────────▼──────────────────────┐
        │                      PostgreSQL 16                     │
        │          catalogdb     │    cartdb    │    orders      │
        └────────────────────────────────────────────────────────┘

          ┌──────────────────────────────────────────────────┐
          │                  Admin  :8081                    │
          │            Node.js 22 / Express                  │
          └────────────────────────┬─────────────────────────┘
                                   │ SQL directo
          ┌────────────────────────▼─────────────────────────┐
          │                  PostgreSQL 16                   │
          └──────────────────────────────────────────────────┘
```

### Flujo de comunicación

| Origen     | Destino    | Protocolo | Descripción                              |
|------------|------------|-----------|------------------------------------------|
| UI         | Catalog    | HTTP REST | Listar y consultar productos             |
| UI         | Cart       | HTTP REST | Agregar, quitar y consultar carrito      |
| UI         | Checkout   | HTTP REST | Iniciar y confirmar el proceso de pago   |
| UI         | Orders     | HTTP REST | Consultar historial de órdenes           |
| Checkout   | Orders     | HTTP REST | Crear orden al confirmar checkout        |
| Checkout   | Redis      | TCP       | Persistencia de sesión de checkout       |
| Catalog    | PostgreSQL | TCP       | Base de datos `catalogdb`                |
| Cart       | PostgreSQL | TCP       | Base de datos `cartdb`                   |
| Orders     | PostgreSQL | TCP       | Base de datos `orders`                   |
| Admin      | PostgreSQL | TCP       | Acceso directo a todas las bases         |

---

## Tecnologías por servicio

| Servicio     | Lenguaje       | Framework        | Runtime         | Persistencia      | Puerto externo |
|--------------|----------------|------------------|-----------------|-------------------|----------------|
| **ui**       | TypeScript     | Express          | Node.js 22      | —                 | 8080           |
| **catalog**  | Go 1.24        | Gin + GORM       | Alpine Linux    | PostgreSQL        | —              |
| **cart**     | Python 3.12    | FastAPI          | Python slim     | PostgreSQL        | —              |
| **checkout** | TypeScript     | NestJS           | Node.js 22      | Redis             | —              |
| **orders**   | Go 1.24        | Gin + GORM       | Alpine Linux    | PostgreSQL        | —              |
| **admin**    | TypeScript     | Express          | Node.js 22      | PostgreSQL        | 8081           |
| **db**       | —              | PostgreSQL 16    | —               | —                 | —              |
| **redis**    | —              | Redis 7          | Alpine Linux    | —                 | —              |

### Dependencias clave

| Servicio     | Dependencias destacadas                                               |
|--------------|-----------------------------------------------------------------------|
| **catalog**  | `gin-gonic/gin`, `gorm`, `go-gorm/postgres`, OpenTelemetry           |
| **cart**     | `FastAPI`, `Uvicorn`, `Pydantic`, `psycopg2`, Prometheus client       |
| **checkout** | `NestJS`, `ioredis`, `class-validator`, OpenTelemetry                 |
| **orders**   | `gin-gonic/gin`, `gorm`, `go-gorm/postgres`, Prometheus              |
| **ui**       | `express`, `http-proxy-middleware`                                    |
| **admin**    | `express`, `pg`, `jsonwebtoken`, `cookie-parser`                      |

---

## Variables de entorno

### UI
| Variable                        | Descripción                  | Default               |
|---------------------------------|------------------------------|-----------------------|
| `RETAIL_UI_ENDPOINTS_CATALOG`   | URL del servicio catalog     | `http://catalog:8080` |
| `RETAIL_UI_ENDPOINTS_CARTS`     | URL del servicio cart        | `http://carts:8080`   |
| `RETAIL_UI_ENDPOINTS_CHECKOUT`  | URL del servicio checkout    | `http://checkout:8080`|
| `RETAIL_UI_ENDPOINTS_ORDERS`    | URL del servicio orders      | `http://orders:8080`  |

### Catalog / Orders / Cart
| Variable                               | Descripción           | Default          |
|----------------------------------------|-----------------------|------------------|
| `RETAIL_CATALOG_PERSISTENCE_PROVIDER`  | Tipo de persistencia  | `postgres`       |
| `RETAIL_CATALOG_PERSISTENCE_ENDPOINT`  | Host:Puerto de la DB  | `db:5432`        |
| `DB_PASSWORD`                          | Contraseña PostgreSQL | `«Obligatoria, sin valor por defecto»` |

### Checkout
| Variable                                   | Descripción              | Default               |
|--------------------------------------------|--------------------------|------------------------|
| `RETAIL_CHECKOUT_PERSISTENCE_PROVIDER`     | Tipo de persistencia     | `redis`               |
| `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL`    | URL de Redis             | `redis://redis:6379`  |
| `RETAIL_CHECKOUT_ENDPOINTS_ORDERS`         | URL del servicio orders  | `http://orders:8080`  |

### Admin
| Variable            | Descripción                | Default                   |
|---------------------|----------------------------|---------------------------|
| `ADMIN_JWT_SECRET`  | Secreto para tokens JWT    | `«Obligatoria, sin valor por defecto»` |

---

## Estructura del repositorio

```
app/
├── docker-compose.yml
├── init-db.sql
└── src/
    ├── catalog/        # Go - Catálogo de productos
    ├── cart/           # Python - Carrito de compras
    ├── checkout/       # TypeScript/NestJS - Proceso de pago
    ├── orders/         # Go - Gestión de órdenes
    ├── ui/             # TypeScript/Express - Frontend
    └── admin/          # TypeScript/Express - Panel de administración
```

---
## Infraestructura desplegado (Terraform)

```mermaid
flowchart TB
    User([Usuario / Navegador])

    subgraph GitHub ["GitHub (CI/CD & Control de Versiones)"]
        Repo["Repositorio Tero<br/>(App + Terraform + K8s)"]
        GHA["GitHub Actions<br/>(Lint, Sonar, Trivy, Build & Push)"]
        Repo --> GHA
    end

    subgraph AWS ["AWS Cloud (us-east-1)"]
        subgraph Managed ["Servicios Gestionados (Fuera de VPC)"]
            ECR[("Amazon ECR<br/>(tero-web-app)<br/>scan_on_push = true")]
            EB["Amazon EventBridge<br/>1. Cron diario (rate 1 day)<br/>2. Evento ECR Image Scan"]
            Lambda["AWS Lambda<br/>(tero-dev-ecr-security-monitor)<br/>Python 3.12"]
            SNS["Amazon SNS<br/>(security-alerts)"]
            S3[("Amazon S3<br/>Terraform Remote State<br/>(tero-bucket-2026)")]
            CW["Amazon CloudWatch<br/>(Logs & Métricas)"]
        end

        subgraph VPC ["VPC: tero-vpc (10.0.0.0/16)"]
            subgraph PubSub ["Subredes Públicas (10.0.1.0/24, 10.0.2.0/24)"]
                ALB["Application Load Balancer<br/>(AWS ALB Controller)"]
            end

            subgraph PrivSub ["Subredes Privadas (10.0.3.0/24, 10.0.4.0/24)"]
                subgraph EKS ["Amazon EKS (tero-eks - Fargate)"]
                    UI["ui :8080<br/>(Node.js)"]
                    Admin["admin :8081<br/>(Node.js)"]
                    Catalog["catalog :8080<br/>(Go)"]
                    Cart["cart :8080<br/>(Python)"]
                    Checkout["checkout :8080<br/>(NestJS)"]
                    Orders["orders :8080<br/>(Go)"]
                    Redis[("Redis 7<br/>(Pod)")]

                    subgraph O11Y ["Namespace: observability (Kustomize)"]
                        Alloy["Grafana Alloy<br/>(Logs -> Loki / OTLP 4317, 4318)"]
                        KSM["kube-state-metrics<br/>(Estado Pods & Workloads)"]
                        Prom[("Prometheus<br/>(Métricas)")]
                        Loki[("Loki<br/>(Logs)")]
                        Jaeger[("Jaeger<br/>(Trazas)")]
                        LogGen["Log Generator"]
                        Grafana["Grafana<br/>(Carpeta: EKS o11y)"]
                    end
                end

                RDS[("Amazon RDS<br/>PostgreSQL 16<br/>(catalogdb, cartdb, orders)")]
            end
        end
    end

    AdminEmail([Email Equipo DevOps])

    %% Flujo de tráfico de usuario
    User -->|HTTP/HTTPS| ALB
    ALB --> UI
    ALB --> Admin
    UI --> Catalog
    UI --> Cart
    UI --> Checkout
    UI --> Orders
    Checkout --> Orders
    Checkout --> Redis

    %% Conexiones a Base de Datos
    Catalog -->|TCP 5432| RDS
    Cart -->|TCP 5432| RDS
    Orders -->|TCP 5432| RDS
    Admin -->|TCP 5432| RDS

    %% Flujo CI/CD y Despliegue
    GHA -->|1. Push imágenes| ECR
    GHA -->|2. kubectl apply -k / helm deploy| EKS
    EKS -.->|Pull imágenes| ECR

    %% Flujo Serverless de Seguridad (Detectivo Continuo)
    EB -->|Dispara re-escaneo / evalúa| Lambda
    Lambda <-->|StartImageScan / Describe| ECR
    Lambda -->|Publica alerta CRITICAL/HIGH| SNS
    SNS -->|Notificación| AdminEmail
    Lambda -.->|Logs| CW
    EKS -.->|Logs & Métricas| CW

    %% Flujo de Observabilidad (o11y)
    ALB -.->|/grafana| Grafana
    KSM -->|kube_pod_status_phase / restarts| Prom
    Alloy -->|Push logs| Loki
    Alloy -->|OTLP traces| Jaeger
    LogGen -.->|Logs de prueba| Alloy
    Grafana -->|Consulta métricas| Prom
    Grafana -->|Consulta logs| Loki
    Grafana -->|Consulta trazas| Jaeger
```

---

## Despliegue en AWS (EKS 100% Fargate)

La infraestructura (`infra/` + `modules/`) levanta un cluster EKS sin nodos EC2: todos los pods corren en Fargate.

- **Perfil Fargate `tero`**: microservicios (namespace `tero`).
- **Perfil Fargate `kube-system`**: CoreDNS (addon administrado con `computeType = Fargate`) y AWS Load Balancer Controller.
- **Rol**: `LabRole` se usa como rol del control plane y como pod execution role de Fargate.

### Credenciales del AWS Load Balancer Controller

En AWS Academy no se pueden crear roles IAM (sin IRSA ni Pod Identity) y Fargate no expone IMDS, así que el controlador toma las credenciales de la sesión del Learner Lab desde el Secret `kube-system/aws-lab-credentials`. El job `deploy-eks` del pipeline lo crea/refresca en cada deploy. Para hacerlo a mano:

```bash
aws eks update-kubeconfig --name tero-eks --region us-east-1
eval "$(aws configure export-credentials --format env)"
kubectl -n kube-system create secret generic aws-lab-credentials \
  --from-literal=AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID" \
  --from-literal=AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY" \
  --from-literal=AWS_SESSION_TOKEN="$AWS_SESSION_TOKEN" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n kube-system rollout restart deployment/aws-load-balancer-controller
```

Cuando la sesión del lab expira, el ALB sigue funcionando, pero el controlador no puede registrar pods nuevos hasta refrescar el Secret.

## CI/CD y DevSecOps con GitHub Actions

## Pipeline CI/CD

*Orquestación de workflows*

El pipeline integra la validación de infraestructura, los controles de
seguridad, la construcción y el despliegue de la aplicación.

```mermaid
flowchart TB
    trigger["PR, push o ejecución manual"] --> infra["Terraform: fmt, init, validate, plan"]
    infra --> mode{"¿Ejecución en main?"}
    mode -->|"Sí, sin PR"| apply["Terraform apply"]
    mode -->|"PR u otra rama"| scan["Git-secrets y Gitleaks"]
    apply --> scan
    scan --> sonar["SonarCloud"]
    sonar --> build["Matriz: SCA, build, Trivy image"]
    build --> condition{"¿Ejecución en main?"}
    condition -->|"Sí, sin PR"| push["Publicación en ECR"]
    push --> deploy["Despliegue EKS"]
    deploy --> newman["Pruebas Newman"]
    newman --> o11y["Validación y despliegue observabilidad"]
    condition -->|"PR u otra rama"| validate["Validación de observabilidad"]
```

El punto de entrada es .github/workflows/orchestrator.yml (Tero CI/CD Orchestrator). Se ejecuta ante un push a main, un pull request dirigido a main o una ejecución manual (workflow_dispatch). Invoca tres workflows reutilizables mediante workflow_call, en orden: infraestructura, aplicación y observabilidad. Las dependencias needs impiden avanzar a la siguiente etapa cuando falla una etapa requerida. El grupo de concurrencia tero-${{ github.ref }} evita ejecuciones simultáneas para una misma referencia, sin cancelar la ejecución en curso.

El diagrama representa el flujo exitoso entre etapas y los principales puntos de bloqueo de seguridad. La matriz debe completar sus jobs correctamente antes del despliegue. Los jobs de publicación, despliegue y pruebas contra EKS están condicionados a main y a que el evento no sea pull_request.

| Etapa | Pull request a `main` | Push a `main` o ejecución manual en `main` |
|---|---|---|
| Infraestructura | Formato, init, validate, plan y comentario del plan en PR | Formato, init, validate, plan y apply |
| Secret Scanning y SonarCloud | Sí | Sí |
| SCA, build y escaneo de imágenes | Sí | Sí |
| Publicación ECR, despliegue EKS y Newman | No | Sí |
| Validación de observabilidad | Sí | Sí |
| Despliegue Grafana | No | Sí |

La ejecución manual desde otra rama realiza las validaciones, sin publicación ni despliegue. La infraestructura se procesa antes del análisis de aplicación; por tanto, un fallo de seguridad de la aplicación bloquea sus etapas posteriores, pero no revierte un terraform apply ya ejecutado.

| Control | Herramienta y alcance | Criterio de bloqueo |
|---|---|---|
| Secret Scanning | `git-secrets --register-aws` y `--scan -r`; patrones AWS | Hallazgo detectado: salida no exitosa |
| Secret Scanning | Gitleaks v8.30.1, `dir /repo/src`, reglas por defecto y `.gitleaks.toml` | Hallazgo detectado: `--exit-code 1` |
| Secret Scanning histórico | Gitleaks `git /repo`, historial completo disponible mediante `fetch-depth: 0`; excepciones específicas en `.gitleaksignore` | Hallazgo no excluido: salida no exitosa |
| SAST y calidad | SonarCloud, job `sonar`, después de `secret-scan` | El fallo del job bloquea el build; el bloqueo por Quality Gate requiere verificar la configuración efectiva de SonarCloud |
| SCA | Trivy `fs`, dependencias de cada microservicio antes del build | CVE HIGH o CRITICAL con corrección disponible (`ignore-unfixed: true`, `exit-code: 1`) |
| Container Image Scanning | Trivy sobre cada imagen construida, paquetes OS y librerías | Mismo criterio HIGH/CRITICAL con corrección disponible |
| Pruebas de integración | Newman contra la URL del ALB, después de desplegar | Fallo de Newman impide avanzar a observabilidad |

## Secret Scanning: ajuste de reglas y resultados

Durante la implementación del Secret Scanning identificamos falsos negativos en las reglas predeterminadas de Gitleaks. Adaptamos la configuración mediante una regla personalizada (tero-hardcoded-secret-fallback) en .gitleaks.toml, que detecta credenciales hardcodeadas utilizadas como valores alternativos de variables de entorno en JavaScript/TypeScript (process.env con || o ??). Conservamos las reglas originales mediante [extend] y useDefault = true.

Conservamos las reglas originales y validamos experimentalmente la mejora: pasamos de cero hallazgos a tres credenciales detectadas, obteniendo un código de salida 1 que permite bloquear el pipeline. Los hallazgos corresponden al secreto JWT, la contraseña administrativa y la contraseña PostgreSQL en src/admin/src/app.ts. No se reproducen sus valores en los informes: --redact oculta los secretos en la salida.

| Prueba local | Hallazgos | Resultado |
|---|---:|---|
| Gitleaks filesystem con reglas predeterminadas | 0 | No detectó los fallbacks identificados |
| Gitleaks filesystem con configuración personalizada | 3 | Código de salida 1 |

Reproducción local desde la raíz del repositorio:

```sudo docker run --rm \
  -v "$PWD:/repo:ro" \
  zricethezav/gitleaks:v8.30.1 \
  dir /repo/src --config /repo/.gitleaks.toml \
  --redact --exit-code 1 -v
  echo "Exit code: $?"
```

La prueba local confirma el detector y su código de salida; queda por registrar evidencia del bloqueo en GitHub Actions y de la remediación de los fallbacks. La regla personalizada se carga explícitamente en el escaneo de código fuente; el paso histórico mantiene su comando y sus exclusiones existentes. La regla no cubre todos los patrones de credenciales ni todos los lenguajes. Se recomienda eliminar valores alternativos sensibles, exigir las variables necesarias al iniciar la aplicación y rotar cualquier credencial real expuesta.

## SCA y escaneo de imágenes

Trivy filesystem analiza los archivos de dependencias (package-lock.json, yarn.lock, go.mod, requirements.txt) antes de construir cada imagen. Trivy image analiza posteriormente los componentes detectables en la imagen resultante, incluidas librerías y paquetes del sistema operativo. Ambos controles son complementarios y preceden a la publicación en ECR.

El escaneo filesystem final reportó cero hallazgos para los seis microservicios dentro de los filtros HIGH/CRITICAL con corrección disponible, excluyendo dependencias de desarrollo por defecto. Esto no implica ausencia de otras vulnerabilidades. Se recomienda mantener lockfiles consistentes con el build y revisar también vulnerabilidades de menor severidad o sin parche disponible. 

## Configuración del despliegue y secretos

| Tipo | Nombre | Uso |
|---|---|---|
| Secret | `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` | Credenciales temporales AWS Academy; Terraform, ECR, EKS y Grafana |
| Secret | `SONAR_TOKEN` | Autenticación del análisis SonarCloud |
| Secret | `ADMIN_USERNAME`, `ADMIN_PASSWORD`, `ADMIN_JWT_SECRET` | Autenticación de Admin en Kubernetes |
| Secret | `GRAFANA_ADMIN_PASSWORD` | Contraseña de Grafana; si no existe Secret previo y no se proporciona, el script genera una |
| Variable | `AWS_REGION` | Región utilizada por los jobs de aplicación |
| Variable | `RDS_IDENTIFIER` | Identificador de la instancia RDS |

Los workflows reutilizables reciben los secretos con secrets: inherit. Los scripts de .github/scripts/ preparan los recursos del despliegue:

| Script | Responsabilidad |
|---|---|
| `setup-catalog-db.sh` | Consulta endpoint y secreto administrado de RDS en AWS Secrets Manager; crea ConfigMaps y `rds-db-secret` con archivos temporales protegidos |
| `setup-cart-db.sh` | Crea el ConfigMap con el host de RDS para Cart |
| `setup-db-rds.sh` | Valida ConfigMap y Secret, crea el ConfigMap SQL y ejecuta el Job `init-rds-db`, esperando su finalización |
| `admin-db.sh` | Configura endpoint, certificado CA de RDS y `admin-auth-secret` a partir de los secretos de GitHub |
| `deploy-o11y.sh` | Aplica Kustomize de observabilidad, configura el Secret de Grafana, verifica rollout y salud HTTP en el ALB compartido |

Las imágenes de los seis microservicios se identifican en ECR mediante tero-web-app:<servicio>-<github.sha>. El job de despliegue utiliza esas etiquetas para aplicar los manifiestos y verifica los rollouts. La URL del ALB se transmite a Newman mediante el output alb_url. Grafana se despliega posteriormente en observability y comparte el ALB de Tero mediante IngressGroup, bajo /grafana/.

### Testing y Calidad (Pruebas de Integración)

Las pruebas funcionales y de integración entre microservicios se ejecutan automáticamente con **Postman + Newman** en el job `integration-tests` de GitHub Actions, inmediatamente después del despliegue en EKS Fargate (`deploy-eks`), apuntando al Application Load Balancer (ALB) expuesto por `ui-ingress`.

## Qué valida cada prueba

| # | Prueba | Microservicios / Componentes | Qué se espera |
|---|--------|------------------------------|---------------|
| 1 | **UI Home** (`GET /`) | ALB → `ui` | El frontend responde `200 OK` y sirve la tienda. |
| 2 | **UI → Catalog** (`GET /api/catalog/products`) | `ui` → `catalog` → PostgreSQL (`catalogdb`) | Responde `200 OK` en menos de 2 segundos con el listado de productos. |
| 3 | **UI → Cart** (`POST /api/carts/:user/items`) | `ui` → `cart` → PostgreSQL (`cartdb`) | Responde `200` o `201` al persistir un artículo en el carrito. |
| 4 | **UI → Checkout** (`POST /api/checkout/:user/update`) | `ui` → `checkout` → `redis` | Responde `200` o `201`, guarda la sesión en Redis y calcula correctamente el `subtotal` (`14900`). |
| 5 | **UI → Orders** (`GET /api/orders`) | `ui` → `orders` → PostgreSQL (`orders`) | Responde `200 OK` devolviendo el historial de órdenes. |

# Ejecución local

Con los servicios levantados mediante `docker compose up` (o apuntando al ALB de EKS):

```bash
npx newman run tests/tero-integration.postman_collection.json \
  --env-var "baseUrl=http://localhost:8080"
```

### Informe de resultados y recomendaciones

Las pruebas automatizadas validaron la disponibilidad del frontend (ui) y la comunicación proxy hacia el microservicio catalog junto con su persistencia en PostgreSQL (RDS), obteniendo un 100% de aserciones exitosas y tiempos de respuesta inferiores a 2 segundos a través del ALB en EKS Fargate. Como hallazgo principal, la integración directa contra el ALB permite verificar el enrutamiento real de Kubernetes sin exponer servicios internos (ClusterIP). Se recomienda ampliar la colección de Newman para cubrir el flujo transaccional completo (agregar productos al carrito en cart, confirmar el pago en checkout con redis y verificar la creación de la orden en orders).

Se utilizó asistencia de IA generativa para estructurar el módulo de Terraform y el script en Python de la función Lambda de monitoreo en ECR, los cuales fueron revisados, adaptados y probados por el equipo

## Decisiones de diseño

### PostgreSQL en Amazon RDS

Para la persistencia relacional de Tero elegimos **Amazon RDS con
PostgreSQL**. La base de datos se ejecuta fuera del clúster EKS y está
separada del ciclo de vida de los pods de la aplicación.

Catalog, Cart y Orders utilizan bases de datos separadas dentro de una
misma instancia PostgreSQL. Admin también se conecta a PostgreSQL para
consultar la información que necesita.

Esta decisión nos permitió utilizar un motor de base de datos administrado
por AWS y reducir las tareas operativas necesarias para mantener
PostgreSQL dentro de Kubernetes.

Una alternativa era desplegar PostgreSQL como carga de trabajo en EKS
Fargate y utilizar un volumen persistente mediante Amazon
EFS. Esto permitiría conservar los archivos de la base de datos al
reemplazar un pod.

Sin embargo, EFS proporciona almacenamiento de archivos: el equipo
igualmente debería desplegar y administrar PostgreSQL, incluyendo su
configuración, mantenimiento, respaldos y recuperación. Además, en
Fargate los volúmenes persistentes de EFS requieren aprovisionamiento
estático.

Elegimos RDS para simplificar la operación del motor de base de datos y
mantener su persistencia separada de los pods.

## Mejora pendiente: respaldos y recuperación de RDS

El módulo de RDS configura un período de retención de siete días para los
respaldos automáticos y solicita un snapshot final al destruir la instancia.

Como mejora, se propone revisar la configuración de los respaldos,
monitorear que se completen correctamente y probar la recuperación de los
datos. También queda como mejora, configurar Terraform para crear una
nueva instancia a partir de un snapshot existente.

### EKS con Fargate

Elegimos EKS con Fargate para ejecutar los microservicios en Kubernetes sin
administrar nodos EC2 de trabajo. Esto reduce la operación de los nodos y
permite centrarnos en los despliegues y servicios.

Como contrapartida, debimos adaptar componentes y permisos a las
restricciones de Fargate y de AWS Academy. Por ejemplo, el AWS Load Balancer
Controller utiliza credenciales temporales del laboratorio que deben
renovarse.

### GitHub Flow y protección de la rama principal

*main → rama de trabajo → PR con controles → main*

Adoptamos GitHub Flow para mantener un proceso de trabajo sencillo,
adecuado a un equipo pequeño. Las tareas se desarrollan en ramas de corta
duración y se integran a `main` mediante pull requests.

La rama principal está protegida y los cambios deben cumplir los controles
configurados antes de integrarse, incluidos el análisis de secretos y el
análisis de Sonar. 

## Seguridad integrada en CI/CD

Integramos controles en GitHub Actions para detectar problemas durante el
desarrollo y antes del despliegue:

- Gitleaks y git-secrets para la detección de posibles secretos.
- SonarCloud para el análisis de código y calidad.
- Trivy para el análisis de dependencias e imágenes.
- Newman para pruebas funcionales y de integración después del despliegue.

Los criterios concretos de bloqueo y el alcance de cada herramienta se
detallan en la sección de CI/CD. El análisis de infraestructura se ejecuta
antes de los controles de aplicación; por lo tanto, un fallo posterior de
seguridad no revierte un `terraform apply` ya ejecutado.

## Servicio Serverles

Elegimos implementar el módulo Terraform `modules/ecr-security` configura una función AWS Lambda en Python 3.12 para monitorear vulnerabilidades de las imágenes almacenadas en Amazon ECR. Su objetivo es detectar hallazgos después de la publicación y enviar alertas; este monitoreo complementa los escaneos de Trivy del pipeline y no actúa como gate previo al despliegue.

```mermaid
flowchart TB
    schedule["EventBridge: cada día"] -->|"RESCAN_ALL"| lambda["Lambda de seguridad"]
    lambda -->|"Solicita escaneo"| ecr["Amazon ECR"]
    ecr -->|"Evento de escaneo"| event["EventBridge"]
    event --> lambda
    lambda -->|"HIGH o CRITICAL"| sns["SNS"]
    sns --> mail["Correo del equipo"]
    lambda -. "Registros de ejecución" .-> logs["CloudWatch Logs"]
```

El monitoreo continuo de vulnerabilidades en las imágenes de contenedor se aprovisiona mediante el módulo *ECR-SECURITY de Terraform* y se ejecuta en la función AWS Lambda *tero-dev-ecr-security-monitor* (ecr_security_monitor.py) en us-east-1, disparada por *EventBridge[cite: 2]. El código en Python de la función fue desarrollado con apoyo de **IA generativa*.

---

### Funcionamiento

La función opera en dos flujos según el evento recibido:

* *Re-escaneo programado (action: "RESCAN_ALL"):* Busca la imagen más reciente por cada microservicio configurado en SERVICES dentro del repositorio ECR_REPO_NAME y solicita un nuevo escaneo en Amazon ECR (start_image_scan), manejando LimitExceededException cuando ya se alcanzó el límite de re-escaneo de 24 horas.
* *Evaluación de escaneo completado (ECR Image Scan):* Revisa el conteo de hallazgos (finding-severity-counts) y, si detecta vulnerabilidades CRITICAL o HIGH (critical > 0 o high > 0), publica una notificación en *Amazon SNS* (SNS_TOPIC_ARN) indicando el microservicio, repositorio, tag, cantidades por severidad y los pasos de remediación (revisar el CVE en ECR, actualizar en ./src/<servicio> y hacer commit/PR a main para validar con Trivy y desplegar vía GitHub Actions).

---

### Infraestructura y Configuración

* *Módulo Terraform (ECR-SECURITY):* Aprovisiona y configura la infraestructura asociada al monitoreo de seguridad en ECR (incluyendo la función Lambda tero-dev-ecr-security-monitor, las reglas de *EventBridge* y los recursos/permisos correspondientes).
* *Variables de entorno:* SNS_TOPIC_ARN, ECR_REPO_NAME y SERVICES (lista separada por comas, por ejemplo ui,catalog,cart,checkout,orders,admin).
* *Desencadenadores:* Reglas de *EventBridge* configuradas para invocar la función tanto de forma programada (RESCAN_ALL) como ante eventos de finalización de escaneo de imágenes en ECR.

## Observabilidad (o11y)

El clúster cuenta con un stack de observabilidad desplegado en el namespace observability sobre *EKS Fargate* para centralizar *métricas, **logs* y *trazas*, junto con dashboards listos en Grafana.

(Usuario "admin")
(Password: kubectl get secret grafana-admin -n observability -o jsonpath='{.data.password}' | base64 -d; echo)

---

### Herramientas Utilizadas

* *Grafana:* Visualización centralizada de métricas, logs y trazas, con datasources configurados y dashboards cargados automáticamente en la carpeta *EKS o11y*.
* *Prometheus:* Recolección y consulta de métricas del clúster y de los servicios.
* *kube-state-metrics:* Expone métricas del estado de los recursos de Kubernetes (fases de pods, reinicios de contenedores, deployments y réplicas) hacia Prometheus, lo que permite monitorear el estado de los pods en EKS Fargate sin depender de agentes en el host.
* *Loki:* Almacenamiento y consulta de logs de los pods del clúster.
* *Grafana Alloy:* Colector que toma los logs de los pods para enviarlos a Loki y recibe trazas OTLP para reenviarlas a Jaeger.
* *Jaeger:* Plataforma para buscar y visualizar trazas distribuidas.
* *Log Generator:* Componente auxiliar que genera logs de prueba para validar la ingesta y visualización en Loki y Grafana.

---

### Dashboards

Los dashboards se cargan automáticamente en Grafana dentro de la carpeta *EKS o11y* con refresco cada 15s:

1. *Observability Stack Overview (observability-stack.json):*
   * Muestra los pods en ejecución (Running) por namespace, el total de pods activos y los que están en estados problemáticos (Pending, Failed o Unknown).
   * Incluye un visor de logs del namespace observability desde Loki y una tabla con trazas recientes de Jaeger.

2. *Tero Workloads & Logs (demo-app.json):*
   * Enfocado en los servicios del namespace tero.
   * Muestra los pods en ejecución por pod, los reinicios de contenedores y un visor con los logs de tero desde Loki.

### Destruir la infraestructura

Verificar previamente la cuenta AWS (aws sts get-caller-identity) y el contexto Kubernetes (kubectl config current-context). Conservar el backend remoto y no continuar si el estado no corresponde a Tero. Si cambió la configuración del backend, verificar bucket, clave y región antes de usar terraform init -reconfigure.

Borrar primero el Ingress para que el controlador elimine el ALB (si no, el ALB queda huérfano y bloquea el borrado de la VPC). El controlador además deja un security group k8s-traffic-<cluster>-* que también bloquea la VPC, así que hay que borrarlo antes del destroy:

```kubectl delete ingress grafana-ingress -n observability --ignore-not-found
kubectl delete -f k8s/03-ingress.yaml
# esperar a que el ALB desaparezca: aws elbv2 describe-load-balancers
# Verificar cuenta, VPC y grupo exacto antes de eliminar un SG residual.
aws ec2 describe-security-groups --filters Name=group-name,Values='k8s-traffic-*' \
  --query 'SecurityGroups[].{Id:GroupId,Vpc:VpcId,Name:GroupName}' --output table
# Solo si se confirmó que pertenece a Tero y ya no está en uso:
# aws ec2 delete-security-group --group-id <ID_VERIFICADO>
cd infra
terraform init
terraform workspace show
terraform state list
# Confirmar cuenta, backend, workspace y recursos antes de aplicar.
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan```


