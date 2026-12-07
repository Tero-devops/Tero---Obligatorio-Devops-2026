# Tero - Aplicación de ejemplo

Tero es una tienda en línea basada en microservicios. Permite explorar un catálogo de productos por categoría, gestionar un carrito de compras, realizar el checkout y consultar órdenes. Incluye un panel de administración para gestionar productos y ver órdenes.

> Los nombres técnicos (servicios `catalog`, `carts`, `orders`, `checkout`, variables `RETAIL_*`, usuario de base de datos `retail_user`) se mantienen tal como los dejó el equipo de desarrollo original.

## Requisitos previos

- [Docker](https://docs.docker.com/get-docker/) 24+
- [Docker Compose](https://docs.docker.com/compose/install/) v2.20+

## Inicio rápido

```bash
docker compose up --build
```

| Servicio | URL                   |
|----------|-----------------------|
| Tienda   | http://localhost:8080 |
| Admin    | http://localhost:8081 |

Credenciales del admin por defecto: `admin` / `admin`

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
| `DB_PASSWORD`                          | Contraseña PostgreSQL | `retailpassword` |

### Checkout
| Variable                                   | Descripción              | Default               |
|--------------------------------------------|--------------------------|------------------------|
| `RETAIL_CHECKOUT_PERSISTENCE_PROVIDER`     | Tipo de persistencia     | `redis`               |
| `RETAIL_CHECKOUT_PERSISTENCE_REDIS_URL`    | URL de Redis             | `redis://redis:6379`  |
| `RETAIL_CHECKOUT_ENDPOINTS_ORDERS`         | URL del servicio orders  | `http://orders:8080`  |

### Admin
| Variable            | Descripción                | Default                   |
|---------------------|----------------------------|---------------------------|
| `ADMIN_USERNAME`    | Usuario administrador      | `admin`                   |
| `ADMIN_PASSWORD`    | Contraseña administrador   | `admin`                   |
| `ADMIN_JWT_SECRET`  | Secreto para tokens JWT    | `change-me-in-production` |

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

## Testing y Calidad (Pruebas de Integración)

Las pruebas funcionales y de integración entre microservicios se ejecutan automáticamente con **Postman + Newman** en el job `integration-tests` de GitHub Actions, inmediatamente después del despliegue en EKS Fargate (`deploy-eks`), apuntando al Application Load Balancer (ALB) expuesto por `ui-ingress`.

### Qué valida cada prueba

| # | Prueba | Microservicios / Componentes | Qué se espera |
|---|--------|------------------------------|---------------|
| 1 | **UI Home** (`GET /`) | ALB → `ui` | El frontend responde `200 OK` y sirve la tienda. |
| 2 | **UI → Catalog** (`GET /api/catalog/products`) | `ui` → `catalog` → PostgreSQL (`catalogdb`) | Responde `200 OK` en menos de 2 segundos con el listado de productos. |
| 3 | **UI → Cart** (`POST /api/carts/:user/items`) | `ui` → `cart` → PostgreSQL (`cartdb`) | Responde `200` o `201` al persistir un artículo en el carrito. |
| 4 | **UI → Checkout** (`POST /api/checkout/:user/update`) | `ui` → `checkout` → `redis` | Responde `200` o `201`, guarda la sesión en Redis y calcula correctamente el `subtotal` (`14900`). |
| 5 | **UI → Orders** (`GET /api/orders`) | `ui` → `orders` → PostgreSQL (`orders`) | Responde `200 OK` devolviendo el historial de órdenes. |

### Ejecución local

Con los servicios levantados mediante `docker compose up` (o apuntando al ALB de EKS):

```bash
npx newman run tests/tero-integration.postman_collection.json \
  --env-var "baseUrl=http://localhost:8080"
```

### Informe de resultados y recomendaciones

Las pruebas automatizadas validaron la disponibilidad del frontend (ui) y la comunicación proxy hacia el microservicio catalog junto con su persistencia en PostgreSQL (RDS), obteniendo un 100% de aserciones exitosas y tiempos de respuesta inferiores a 2 segundos a través del ALB en EKS Fargate. Como hallazgo principal, la integración directa contra el ALB permite verificar el enrutamiento real de Kubernetes sin exponer servicios internos (ClusterIP). Se recomienda ampliar la colección de Newman para cubrir el flujo transaccional completo (agregar productos al carrito en cart, confirmar el pago en checkout con redis y verificar la creación de la orden en orders).

Se utilizó asistencia de IA generativa para estructurar el módulo de Terraform y el script en Python de la función Lambda de monitoreo en ECR, los cuales fueron revisados, adaptados y probados por el equipo

### Destruir la infraestructura

Borrar primero el Ingress para que el controlador elimine el ALB (si no, el ALB queda huérfano y bloquea el borrado de la VPC). El controlador además deja un security group `k8s-traffic-<cluster>-*` que también bloquea la VPC, así que hay que borrarlo antes del destroy:

```bash
kubectl delete -f k8s/03-ingress.yaml
# esperar a que el ALB desaparezca: aws elbv2 describe-load-balancers
aws ec2 describe-security-groups --filters Name=group-name,Values='k8s-traffic-*' \
  --query 'SecurityGroups[].GroupId' --output text | xargs -n1 aws ec2 delete-security-group --group-id
cd infra && terraform destroy
```
Se utilizó asistencia de IA generativa para estructurar el módulo de Terraform y el script en Python de la función Lambda de monitoreo en ECR, los cuales fueron revisados, adaptados y probados por el equipo