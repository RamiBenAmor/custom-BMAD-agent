# Terra - Terraform Template Selection Agent

🏗️ AI-powered Terraform template discovery using RAG and semantic search.

## Overview

Terra is a BMAD custom agent that helps developers find the right Terraform templates for GCP infrastructure using natural language queries.

### Features

- **Natural Language Search**: Query templates with human language
- **RAG-Powered Retrieval**: Semantic search using HuggingFace embeddings
- **Vector Database**: ChromaDB for fast template matching
- **5 Pre-built GCP Templates**: VPC, Compute, Storage, SQL, Load Balancer
- **BMAD Integration**: Built as a custom BMAD agent

## Installation

### Prerequisites
- Python 3.8+
- pip

### Setup

```bash
# Install dependencies
pip install sentence-transformers chromadb pyyaml

# Run Terra
python [test_terra.py](http://_vscodecontentref_/0)