# We use the 'devel' image which INCLUDES the NVCC compiler.
# This solves the issue if you don't have NVCC on your host.
FROM nvidia/cuda:13.1.1-cudnn-devel-ubuntu24.04

ENV DEBIAN_FRONTEND=noninteractive

# 1. Install Dependencies
# Added 'pciutils' as per your request.
# Added 'git' to clone the repo.
RUN apt-get update && apt-get install -y \
    git \
    build-essential \
    cmake \
    curl \
    libcurl4-openssl-dev \
    libssl-dev \
    pkg-config \
    pciutils \
    && rm -rf /var/lib/apt/lists/*

# 2. Clone llama.cpp
WORKDIR /app
RUN git clone https://github.com/ggml-org/llama.cpp.git .

# 3. Build Argument (Passed from docker-compose)
ARG USE_CUDA=OFF

# 4. Configure and Build
# CRITICAL: Added -DGGML_CURL=ON. Your snippet missed this, 
# but it is required for the '-hf' flag to work.
RUN cmake -B build \
    -DBUILD_SHARED_LIBS=OFF \
    -DGGML_CUDA=${USE_CUDA} \
    -DGGML_CURL=ON \
    && cmake --build build --config Release -j $(nproc) --clean-first \
    --target llama-cli llama-mtmd-cli llama-server llama-gguf-split

# 5. Move binaries to a global location (mimics your 'cp' step)
RUN cp build/bin/llama-* /usr/local/bin/

# 6. Prepare Cache Directory
ENV LLAMA_CACHE="/models_cache"
RUN mkdir -p /models_cache

# 7. Expose Server Port
EXPOSE 8080

# 8. Entrypoint
ENTRYPOINT ["llama-server"]