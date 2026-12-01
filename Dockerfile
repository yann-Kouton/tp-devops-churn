# ---------- Étape 1 « builder » ----------
FROM python:3.12-slim AS builder

WORKDIR /app

# Créer un environnement virtuel /opt/venv
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Installer les dépendances
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt


# ---------- Étape 2 « exécution » ----------
FROM python:3.12-slim AS runtime

WORKDIR /app

# Créer un utilisateur non privilégié
RUN useradd --create-home --uid 10001 appuser

# Copier l'environnement virtuel depuis l'étape builder
COPY --from=builder /opt/venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Copier le code source et le modèle
COPY src/ ./src/
COPY modele/ ./modele/

# Recevoir l'argument de construction VERSION_APP et l'exposer en variable d'environnement
ARG VERSION_APP=dev
ENV VERSION_APP=${VERSION_APP}

# Exposer le port 8000
EXPOSE 8000

# Healthcheck sur /sante (python-slim ne contient pas curl)
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/sante', timeout=3)" || exit 1

# Passer à l'utilisateur non-root
USER appuser

# Lancer l'API
CMD ["uvicorn", "src.api:app", "--host", "0.0.0.0", "--port", "8000"]
