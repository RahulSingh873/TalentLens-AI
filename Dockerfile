# Dockerfile for Hugging Face Spaces (Docker SDK, port 7860)
FROM python:3.11-slim

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_NAME="TalentLens AI" \
    APP_ENV="production" \
    APP_DEBUG="false" \
    HOST="0.0.0.0" \
    PORT="7860" \
    MODEL_DEVICE="cpu" \
    DATA_DIR="/app/data" \
    MODELS_DIR="/app/models" \
    REPORTS_DIR="/app/reports"

# Create non-root user required by Hugging Face Spaces
RUN useradd -m -u 1000 user
WORKDIR /app

# Install minimal system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Install CPU-only PyTorch first to avoid ~2GB CUDA packages on CPU Spaces
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu && \
    pip install --no-cache-dir -r requirements.txt

# Copy project source files
COPY --chown=user:user . .

# Pre-download all-MiniLM-L6-v2 into /app/models/minilm if weights are missing (e.g. gitignored)
RUN python -c "import os; from sentence_transformers import SentenceTransformer; \
    target = '/app/models/minilm'; \
    weights_exist = os.path.exists(os.path.join(target, 'model.safetensors')) or os.path.exists(os.path.join(target, 'pytorch_model.bin')); \
    print('Using bundled weights' if weights_exist else 'Downloading all-MiniLM-L6-v2...'); \
    (None if weights_exist else SentenceTransformer('sentence-transformers/all-MiniLM-L6-v2').save(target))"

# Ensure runtime directories are writable by UID 1000
RUN mkdir -p /app/data /app/models /app/reports && \
    chown -R user:user /app

USER user

EXPOSE 7860

CMD ["uvicorn", "backend.main:app", "--host", "0.0.0.0", "--port", "7860"]
