variable "project_id" {
  description = "GCP Project ID"
  type        = string
  sensitive   = true
}

variable "gcp_region" {
  description = "GCP Region"
  type        = string
  default     = "us-east1"
}

variable "gcp_zone" {
  description = "GCP Zone for CPU instance"
  type        = string
  default     = "us-east1-b"
}

variable "machine_type" {
  description = "Machine type for compute instance"
  type        = string
  default     = "n2-standard-8"
}

variable "gpu_count" {
  description = "Number of GPUs (0 for CPU)"
  type        = number
  default     = 0
}

variable "gpu_type" {
  description = "GPU type (nvidia-tesla-t4, etc)"
  type        = string
  default     = "nvidia-tesla-t4"
}

variable "hf_token" {
  description = "Hugging Face Token for gated models (like Gemma)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "model_id" {
  description = "Hugging Face Model ID to serve"
  type        = string
  default     = "google/gemma-4-E2B-it"
}
