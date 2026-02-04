---
name: "GCP Compute Engine Instance"
description: "Creates a GCP Compute Engine VM instance with startup script and metadata"
resources:
  - google_compute_instance
use_cases:
  - web servers
  - application servers
  - database servers
  - custom workloads
usage_hint: |
  1. Set project_id, instance_name, machine_type in terraform.tfvars
  2. Customize startup_script for your use case
  3. Run `terraform apply` to create the VM
  4. SSH into instance with: gcloud compute ssh <instance-name>
complexity: low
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

variable "instance_name" {
  description = "Name of the Compute instance"
  type        = string
  default     = "app-server-1"
}

variable "machine_type" {
  description = "Machine type"
  type        = string
  default     = "e2-medium"
}

variable "boot_disk_image" {
  description = "Boot disk image"
  type        = string
  default     = "debian-cloud/debian-11"
}

resource "google_compute_instance" "app_server" {
  name         = var.instance_name
  machine_type = var.machine_type
  zone         = "${var.region}-a"

  boot_disk {
    initialize_params {
      image = var.boot_disk_image
      size  = 20
    }
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    apt-get update
    apt-get install -y curl wget git
    echo "Server initialized" > /var/log/startup.log
  EOF

  network_interface {
    network = "default"
    access_config {
      // Ephemeral public IP
    }
  }

  tags = ["http-server", "https-server"]
}

output "instance_self_link" {
  value = google_compute_instance.app_server.self_link
}

output "instance_public_ip" {
  value = google_compute_instance.app_server.network_interface[0].access_config[0].nat_ip
}
