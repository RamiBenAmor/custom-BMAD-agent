---
name: "GCP HTTP Load Balancer"
description: "Creates a global HTTP(S) load balancer with backend services"
resources:
  - google_compute_backend_service
  - google_compute_url_map
  - google_compute_target_http_proxy
  - google_compute_global_forwarding_rule
use_cases:
  - high availability
  - global traffic distribution
  - api endpoints
  - web service distribution
usage_hint: |
  1. Configure backend service with health checks
  2. Set up URL mapping for routing rules
  3. Create HTTP proxy for request handling
  4. Run `terraform apply` to deploy load balancer
  5. Get load balancer IP and access service
complexity: high
---

terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

variable "lb_name" {
  description = "Load balancer name"
  type        = string
  default     = "global-lb"
}

resource "google_compute_health_check" "default" {
  name = "${var.lb_name}-health-check"

  http_health_check {
    port = 80
  }
}

resource "google_compute_backend_service" "default" {
  name            = "${var.lb_name}-backend"
  health_checks   = [google_compute_health_check.default.id]
  protocol        = "HTTP"
  session_affinity = "NONE"
  timeout_sec     = 30

  backend {
    group           = google_compute_instance_group.default.id
    balancing_mode  = "RATE"
    max_rate_per_endpoint = 100
  }
}

resource "google_compute_instance_group" "default" {
  name        = "${var.lb_name}-ig"
  zone        = "${var.region}-a"
  description = "Instance group for load balancer"
}

resource "google_compute_url_map" "default" {
  name            = "${var.lb_name}-url-map"
  default_service = google_compute_backend_service.default.id
}

resource "google_compute_target_http_proxy" "default" {
  name            = "${var.lb_name}-http-proxy"
  url_map         = google_compute_url_map.default.id
}

resource "google_compute_global_forwarding_rule" "default" {
  name       = "${var.lb_name}-forwarding-rule"
  ip_protocol = "TCP"
  load_balancing_scheme = "EXTERNAL"
  port_range = "80"
  target     = google_compute_target_http_proxy.default.id
}

output "load_balancer_ip" {
  value       = google_compute_global_forwarding_rule.default.ip_address
  description = "The external IP address of the load balancer"
}

output "load_balancer_url" {
  value       = "http://${google_compute_global_forwarding_rule.default.ip_address}"
  description = "The URL of the load balancer"
}
