# 1. VPC & Subnets
data "google_compute_image" "ubuntu_gpu" {
  project = "ubuntu-os-cloud"
  family  = "ubuntu-2204-lts"
}
resource "google_compute_network" "ai_vpc" {
  name                    = "ai-vpc"
  auto_create_subnetworks = false
  description             = "AI VPC Network"
}

resource "google_compute_subnetwork" "private_subnet" {
  name          = "ai-private-subnet"
  network       = google_compute_network.ai_vpc.id
  ip_cidr_range = "10.0.0.0/24"
  region        = var.gcp_region

  private_ip_google_access = true
}

# 2. Cloud NAT & Cloud Router
resource "google_compute_router" "ai_router" {
  name    = "ai-router"
  network = google_compute_network.ai_vpc.id
  region  = var.gcp_region
}

resource "google_compute_address" "nat_ip" {
  name         = "ai-nat-ip"
  region       = var.gcp_region
  address_type = "EXTERNAL"
  network_tier = "PREMIUM"
}

resource "google_compute_router_nat" "ai_nat" {
  name                               = "ai-nat"
  router                             = google_compute_router.ai_router.name
  region                             = var.gcp_region
  nat_ip_allocate_option             = "MANUAL_ONLY"
  nat_ips                            = [google_compute_address.nat_ip.self_link]
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    filter = "ERRORS_ONLY"
    enable = true
  }
}

# 3. Firewall Rules
# IAP SSH (port 22) - Identity-Aware Proxy TCP forwarding
resource "google_compute_firewall" "iap_ssh" {
  name        = "ai-iap-ssh"
  network     = google_compute_network.ai_vpc.name
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = ["35.235.240.0/20"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  target_tags = ["gpu-node"]
}

# Load Balancer Health Check (port 8000)
resource "google_compute_firewall" "lb_healthcheck" {
  name        = "ai-lb-healthcheck"
  network     = google_compute_network.ai_vpc.name
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]

  allow {
    protocol = "tcp"
    ports    = ["8000"]
  }

  target_tags = ["gpu-node"]
}

# Allow internal communication
resource "google_compute_firewall" "internal" {
  name        = "ai-internal"
  network     = google_compute_network.ai_vpc.name
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = ["10.0.0.0/24"]

  allow {
    protocol = "tcp"
    ports    = ["22", "8000"]
  }

  target_tags = ["gpu-node"]
}

# 4. Compute Instance (CPU or GPU)
resource "google_compute_instance" "gpu_node" {
  name         = "ai-gpu-node"
  machine_type = var.machine_type
  zone         = var.gcp_zone

  boot_disk {
    initialize_params {
      image = data.google_compute_image.ubuntu_gpu.self_link
      size  = 150
      type  = "pd-ssd"
    }
  }

  # No external IP - private subnet only
  network_interface {
    network    = google_compute_network.ai_vpc.id
    subnetwork = google_compute_subnetwork.private_subnet.id
    network_ip = "10.0.0.10"
  }

  scheduling {
    preemptible         = false
    on_host_maintenance = "MIGRATE"
    automatic_restart    = true
  }

  # guest_accelerator {
  #   type  = var.gpu_type
  #   count = var.gpu_count
  # }

  tags = ["gpu-node"]

  metadata = {
    enable-oslogin = "TRUE"
  }

  service_account {
    scopes = ["cloud-platform"]
  }

  labels = {
    environment = "ai-inference"
  }
}

# 5. Cloud Load Balancing
# Static external IP for Load Balancer
resource "google_compute_global_address" "lb_ip" {
  name         = "ai-lb-ip"
  ip_version   = "IPV4"
  address_type = "EXTERNAL"
}

# Health check
resource "google_compute_health_check" "ai_health" {
  name               = "ai-health-check"
  check_interval_sec = 30
  timeout_sec        = 5
  healthy_threshold  = 2
  unhealthy_threshold = 2

  http_health_check {
    port         = 8000
    request_path = "/health"
  }
}

# Instance group (needed for backend service)
resource "google_compute_instance_group" "ai_ig" {
  name        = "ai-instance-group"
  zone        = var.gcp_zone
  instances   = [google_compute_instance.gpu_node.id]
  named_port {
    name = "http"
    port = 8000
  }
}

# Backend service
resource "google_compute_backend_service" "ai_backend" {
  name        = "ai-backend-service"
  protocol    = "HTTP"
  port_name   = "http"
  health_checks = [google_compute_health_check.ai_health.id]

  backend {
    group           = google_compute_instance_group.ai_ig.id
    balancing_mode  = "UTILIZATION"
    max_utilization = 0.8
  }

  depends_on = [google_compute_instance.gpu_node]
}

# URL map
resource "google_compute_url_map" "ai_urlmap" {
  name            = "ai-url-map"
  default_service = google_compute_backend_service.ai_backend.id
}

# HTTP proxy
resource "google_compute_target_http_proxy" "ai_proxy" {
  name    = "ai-http-proxy"
  url_map = google_compute_url_map.ai_urlmap.id
}

# Forwarding rule (LB)
resource "google_compute_global_forwarding_rule" "ai_lb" {
  name       = "ai-lb-rule"
  target     = google_compute_target_http_proxy.ai_proxy.id
  port_range = "80"
  ip_address = google_compute_global_address.lb_ip.id
}
