output "load_balancer_ip" {
  value       = google_compute_global_address.lb_ip.address
  description = "External IP of the Load Balancer to access the inference endpoint"
}

output "endpoint_url" {
  value       = "http://${google_compute_global_address.lb_ip.address}/v1/completions"
  description = "The URL to access the inference endpoint"
}

output "gpu_private_ip" {
  value       = google_compute_instance.gpu_node.network_interface[0].network_ip
  description = "Private IP of the GPU node"
}

output "gpu_zone" {
  value       = google_compute_instance.gpu_node.zone
  description = "Zone where GPU instance is deployed"
}

output "ssh_command" {
  value       = "gcloud compute ssh ai-gpu-node --zone=${var.gcp_zone} --tunnel-through-iap"
  description = "SSH command to connect to GPU node via IAP"
}
