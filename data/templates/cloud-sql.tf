---
name: "GCP Cloud SQL PostgreSQL"
description: "Creates a managed Cloud SQL PostgreSQL instance with automated backups"
resources:
  - google_sql_database_instance
  - google_sql_database
  - google_sql_user
use_cases:
  - relational databases
  - application backend
  - data warehousing
  - analytics
usage_hint: |
  1. Set project_id, instance_name, database_name, root_password
  2. Configure database_version and tier as needed
  3. Run `terraform apply` to create instance
  4. Connect: psql -h INSTANCE_IP -U postgres -d DATABASE_NAME
complexity: medium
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
  description = "Cloud SQL instance name"
  type        = string
  default     = "postgres-db-1"
}

variable "database_name" {
  description = "Database name"
  type        = string
  default     = "appdb"
}

variable "database_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "POSTGRES_14"
}

variable "tier" {
  description = "Machine tier for the instance"
  type        = string
  default     = "db-f1-micro"
}

variable "root_password" {
  description = "Root password for PostgreSQL"
  type        = string
  sensitive   = true
}

resource "google_sql_database_instance" "main" {
  name             = var.instance_name
  database_version = var.database_version
  region           = var.region
  deletion_protection = false

  settings {
    tier = var.tier

    backup_configuration {
      enabled                        = true
      start_time                     = "03:00"
      backup_retention_settings {
        retained_backups = 7
        retention_unit   = "COUNT"
      }
    }

    ip_configuration {
      require_ssl = true
    }
  }
}

resource "google_sql_database" "database" {
  name     = var.database_name
  instance = google_sql_database_instance.main.name
}

resource "google_sql_user" "root" {
  name     = "postgres"
  instance = google_sql_database_instance.main.name
  password = var.root_password
}

output "instance_connection_name" {
  value = google_sql_database_instance.main.connection_name
}

output "instance_self_link" {
  value = google_sql_database_instance.main.self_link
}
