---
name: "GCP Cloud Storage Bucket"
description: "Creates a Cloud Storage bucket with IAM roles and versioning"
resources:
  - google_storage_bucket
  - google_storage_bucket_iam_member
use_cases:
  - data storage
  - backup storage
  - static website hosting
  - data lake
usage_hint: |
  1. Set project_id, bucket_name, and storage_class
  2. Configure IAM roles for access control
  3. Run `terraform apply` to create bucket
  4. Upload files with: gsutil cp file gs://bucket-name/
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

variable "bucket_name" {
  description = "Name of the Cloud Storage bucket"
  type        = string
}

variable "storage_class" {
  description = "Storage class for the bucket"
  type        = string
  default     = "STANDARD"
}

resource "google_storage_bucket" "data_bucket" {
  name          = var.bucket_name
  location      = var.region
  storage_class = var.storage_class

  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      num_newer_versions = 5
    }
  }
}

resource "google_storage_bucket_iam_member" "viewer" {
  bucket = google_storage_bucket.data_bucket.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:terraform@${var.project_id}.iam.gserviceaccount.com"
}

output "bucket_name" {
  value = google_storage_bucket.data_bucket.name
}

output "bucket_self_link" {
  value = google_storage_bucket.data_bucket.self_link
}
