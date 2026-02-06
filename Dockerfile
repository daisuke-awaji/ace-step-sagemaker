# ACE-Step 1.5 SageMaker Inference Container (Minimal)
FROM nvidia/cuda:12.1.0-cudnn8-runtime-ubuntu22.04

ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1
ENV DEBIAN_FRONTEND=noninteractive

# Install system dependencies
RUN apt-get update && apt-get install -y \
    python3.11 \
    python3.11-dev \
    python3.11-venv \
    python3-pip \
    git \
    ffmpeg \
    libsndfile1 \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Set Python 3.11 as default
RUN update-alternatives --install /usr/bin/python python /usr/bin/python3.11 1 && \
    update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.11 1

# Upgrade pip
RUN python -m pip install --upgrade pip

# Install PyTorch with CUDA
RUN pip install --no-cache-dir \
    torch==2.7.1 \
    torchaudio==2.7.1 \
    torchvision \
    --index-url https://download.pytorch.org/whl/cu121

# Install ACE-Step dependencies
RUN pip install --no-cache-dir \
    transformers>=4.51.0 \
    diffusers \
    scipy>=1.10.1 \
    soundfile>=0.13.1 \
    loguru>=0.7.3 \
    einops>=0.8.1 \
    accelerate>=1.12.0 \
    numba>=0.60.0 \
    vector-quantize-pytorch>=1.27.15 \
    torchao \
    toml \
    peft>=0.7.0 \
    triton>=3.0.0 \
    xxhash \
    huggingface_hub \
    sagemaker-inference

# Clone ACE-Step repository
WORKDIR /opt/program
RUN git clone --depth 1 https://github.com/ace-step/ACE-Step-1.5.git /opt/program/ace-step

# Install ACE-Step
WORKDIR /opt/program/ace-step
RUN pip install -e .

# Copy inference code
COPY code/inference.py /opt/ml/code/inference.py

# Set environment variables for SageMaker
ENV SAGEMAKER_PROGRAM=inference.py
ENV SAGEMAKER_SUBMIT_DIRECTORY=/opt/ml/code
ENV ACESTEP_DEVICE=cuda
ENV ACESTEP_INIT_LLM=false

WORKDIR /opt/ml/code
ENTRYPOINT ["python", "inference.py"]
