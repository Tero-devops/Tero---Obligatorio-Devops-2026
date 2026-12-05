FROM python:3.15.2-alpine AS build

WORKDIR /app

# Crea un entorno para agrupar las dependencias
RUN python -m venv /opt/venv

COPY requirements.txt ./

RUN /opt/venv/bin/pip install --no-cache-dir -r requirements.txt \
    && /opt/venv/bin/python -m pip uninstall -y pip

FROM python:3.15.2-alpine AS runtime

# CVE-2026-124709 │ HIGH
RUN apk add --no-cache --upgrade \
    libcrypto3 \
    libssl3 \
    busybox \
    busybox-binsh \
    ssl_client

WORKDIR /app

# Copia el entorno con las dependencias desde build
COPY --from=build /opt/venv /opt/venv

COPY app/ ./app/

# Hace que se usen Python y Uvicorn del entorno virtual
ENV PATH="/opt/venv/bin:$PATH"

# Elimina el pip global incluido en la imagen base
RUN /usr/local/bin/python -m pip uninstall -y pip

# la instalación ocurre antes del cambio de usuario.
RUN adduser -D appuser
USER appuser

ENV CART_PERSISTENCE_PROVIDER=in-memory
ENV PORT=8080
EXPOSE 8080

# https://docs.docker.com/reference/build-checks/json-args-recommended
# reemplaza shell por uvicorn, uvicorn queda como proceso ppal
# puede recibir señal de docker stop
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port $PORT"]