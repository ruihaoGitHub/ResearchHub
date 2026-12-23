FROM python:3.12-slim-bookworm
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
# Only the command-line client is in this image. The database server is MySQL 8.0.
RUN apt-get update && apt-get install -y --no-install-recommends default-mysql-client \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system research && useradd --system -g research --create-home research
COPY requirements.txt ./
RUN python -m pip install --no-cache-dir -r requirements.txt
COPY app.py role_dashboard.py ./
COPY templates templates
COPY static static
COPY deploy/web-entrypoint.sh /usr/local/bin/research-entrypoint
RUN chmod 0755 /usr/local/bin/research-entrypoint
USER research
EXPOSE 8765
ENTRYPOINT ["/usr/local/bin/research-entrypoint"]
CMD ["python", "-m", "uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8765"]
