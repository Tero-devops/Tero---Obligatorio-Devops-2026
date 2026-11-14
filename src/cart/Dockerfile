FROM python:3.15.2-alpine
WORKDIR /app
COPY . .
RUN pip install --no-cache-dir -r requirements.txt \
    && pip uninstall -y pip

# la instalación ocurre antes del cambio de usuario.
RUN adduser -D appuser
USER appuser

ENV CART_PERSISTENCE_PROVIDER=in-memory
ENV PORT=8080
EXPOSE 8080
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port $PORT"]