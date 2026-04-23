#!/bin/bash
set -e

echo "Starting user_data setup for AI Inference Endpoint"

# Add NVIDIA package repository
apt-get update
apt-get install -y gnupg curl

curl -fsSL https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/3c0c1b8a0b7e65e9a23c1c35d3e0f60d8c6b5e7e.key | gpg --dearmor -o /usr/share/keyrings/nvidiacuda.gpg
echo "deb [signed-by=/usr/share/keyrings/nvidiacuda.gpg] https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/ /" > /etc/apt/sources.list.d/cuda.list

# Install NVIDIA drivers and CUDA
apt-get update
apt-get install -y cuda-drivers cuda-toolkit

# Verify GPU
nvidia-smi

# Install Docker
apt-get install -y docker.io
systemctl enable docker
systemctl start docker

# Install vLLM
pip install vllm

export HF_TOKEN="${hf_token}"
MODEL="${model_id}"

# Run vLLM with OpenAI compatible server
docker run -d --name vllm \
  --runtime nvidia --gpus all \
  --restart unless-stopped \
  -e HF_TOKEN=$HF_TOKEN \
  -v /opt/huggingface:/root/.cache/huggingface \
  -p 8000:8000 \
  --ipc=host \
  vllm/vllm-openai:latest \
  --model $MODEL \
  --max-model-len 2048 \
  --gpu-memory-utilization 0.90 \
  --host 0.0.0.0

echo "vLLM container started with model $MODEL"
