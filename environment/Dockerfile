# Pinned official Python 3.12-slim base image by valid SHA256 digest
FROM python:3.12-slim@sha256:f11725aba18c19664a408902103365eaf8013823ffc56270f921d1dc78a198cb

# Set unprivileged working directory
WORKDIR /app

# Install system utilities & clean apt cache cleanly
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    curl \
    && rm -rf /var/lib/apt/lists/*

# 1. Install lightweight tabular dependencies first (completes in ~10 seconds)
RUN pip install --no-cache-dir \
    numpy==1.26.4 \
    pandas==2.2.2 \
    pyarrow==16.1.0 \
    scikit-learn==1.5.1 \
    tqdm==4.66.4

# 2. Install lightweight CPU PyTorch wheel for fast local builds
RUN pip install --no-cache-dir --index-url https://download.pytorch.org/whl/cpu \
    torch==2.3.1+cpu