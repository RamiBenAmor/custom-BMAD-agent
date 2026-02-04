#!/usr/bin/env python3
"""
Terra - Terraform Template Selection Agent
Simple test script to demonstrate RAG retrieval
"""

import os
import sys
from pathlib import Path

# Add the project to path
project_root = Path(__file__).parent
sys.path.insert(0, str(project_root))

try:
    from sentence_transformers import SentenceTransformer
    import chromadb
    import yaml
except ImportError as e:
    print(f"❌ Missing dependencies: {e}")
    print("\nInstall required packages:")
    print("  pip install sentence-transformers chromadb pyyaml")
    sys.exit(1)


class Terra:
    """Terraform Template RAG Agent"""
    
    def __init__(self, templates_dir="data/templates", chroma_dir=".chromadb"):
        self.templates_dir = Path(templates_dir)
        self.chroma_dir = Path(chroma_dir)
        self.model = SentenceTransformer("all-MiniLM-L6-v2")
        self.client = chromadb.PersistentClient(path=str(self.chroma_dir))
        self.collection = None
        self.templates = {}
        
    def load_templates(self):
        """Load all templates from directory"""
        print("📂 Loading templates...")
        template_files = sorted(self.templates_dir.glob("*.tf"))
        
        for template_file in template_files:
            with open(template_file, 'r') as f:
                content = f.read()
            
            # Parse YAML frontmatter
            if content.startswith('---'):
                parts = content.split('---', 2)
                if len(parts) >= 3:
                    try:
                        metadata = yaml.safe_load(parts[1])
                        template_code = parts[2].strip()
                        
                        self.templates[template_file.stem] = {
                            'metadata': metadata,
                            'code': template_code,
                            'file': str(template_file)
                        }
                        print(f"  ✓ {metadata.get('name', template_file.stem)}")
                    except yaml.YAMLError as e:
                        print(f"  ⚠ Error parsing {template_file.name}: {e}")
        
        print(f"\n✅ Loaded {len(self.templates)} templates\n")
        return len(self.templates) > 0
    
    def ingest_templates(self, force=False):
        """Ingest templates into ChromaDB"""
        if self.collection is None:
            self.collection = self.client.get_or_create_collection(
                name="terraform_templates",
                metadata={"hnsw:space": "cosine"}
            )
        
        # Check if already ingested
        count = self.collection.count()
        if count > 0 and not force:
            print(f"📚 ChromaDB already has {count} templates (use --reingest to force)\n")
            return True
        
        print("🔄 Ingesting templates into ChromaDB...")
        
        for template_id, template_data in self.templates.items():
            metadata = template_data['metadata']
            
            # Create embedding text from metadata and code
            embedding_text = f"""
            Template: {metadata.get('name', '')}
            Description: {metadata.get('description', '')}
            Resources: {', '.join(metadata.get('resources', []))}
            Use Cases: {', '.join(metadata.get('use_cases', []))}
            """
            
            # Embed
            embedding = self.model.encode(embedding_text).tolist()
            
            # Store in ChromaDB
            self.collection.add(
                ids=[template_id],
                embeddings=[embedding],
                metadatas=[{
                    'name': metadata.get('name', ''),
                    'description': metadata.get('description', ''),
                    'resources': ', '.join(metadata.get('resources', [])),
                    'complexity': metadata.get('complexity', ''),
                    'file': template_data['file']
                }],
                documents=[embedding_text]
            )
            print(f"  ✓ {metadata.get('name', template_id)}")
        
        print(f"\n✅ Ingested {len(self.templates)} templates into ChromaDB\n")
        return True
    
    def query(self, user_query, threshold=0.6):
        """Query for matching template"""
        if self.collection is None:
            print("❌ Templates not ingested. Run ingest_templates() first.")
            return None
        
        print(f"🔍 Query: '{user_query}'\n")
        
        # Embed query
        query_embedding = self.model.encode(user_query).tolist()
        
        # Search
        results = self.collection.query(
            query_embeddings=[query_embedding],
            n_results=1
        )
        
        if not results['ids'] or not results['ids'][0]:
            print("❌ No templates found\n")
            return None
        
        template_id = results['ids'][0][0]
        similarity_score = results['distances'][0][0]
        # Convert distance to similarity (for cosine, lower distance = higher similarity)
        relevance_score = 1 - similarity_score
        
        template_data = self.templates[template_id]
        metadata = template_data['metadata']
        
        print("=" * 70)
        print(f"🏗️  TEMPLATE: {metadata.get('name', '')}")
        print("=" * 70)
        print(f"📊 Relevance Score: {relevance_score:.2%}")
        print(f"📝 Description: {metadata.get('description', '')}\n")
        
        print("📦 Resources:")
        for resource in metadata.get('resources', []):
            print(f"   • {resource}")
        
        print(f"\n💡 Use Cases:")
        for use_case in metadata.get('use_cases', []):
            print(f"   • {use_case}")
        
        print(f"\n⚙️  Complexity: {metadata.get('complexity', 'unknown')}")
        
        print(f"\n📋 Usage Instructions:")
        print(metadata.get('usage_hint', 'No instructions provided'))
        
        print(f"\n📄 Template File: {template_data['file']}")
        print("\n" + "=" * 70)
        
        return {
            'id': template_id,
            'metadata': metadata,
            'relevance_score': relevance_score,
            'code': template_data['code']
        }
    
    def list_templates(self):
        """List all available templates"""
        print("📚 Available Terraform Templates:\n")
        for i, (template_id, template_data) in enumerate(self.templates.items(), 1):
            metadata = template_data['metadata']
            print(f"{i}. {metadata.get('name', template_id)}")
            print(f"   {metadata.get('description', '')}")
            print()


def main():
    """Main test function"""
    import argparse
    
    parser = argparse.ArgumentParser(description="Terra - Terraform RAG Agent")
    parser.add_argument('--reingest', action='store_true', help='Force re-ingest templates')
    parser.add_argument('--list', action='store_true', help='List all templates')
    parser.add_argument('query', nargs='?', help='Query for templates')
    
    args = parser.parse_args()
    
    # Initialize agent
    print("🚀 Initializing Terra - Terraform Template Selection Agent\n")
    terra = Terra()
    
    # Load templates
    if not terra.load_templates():
        print("❌ No templates found!")
        sys.exit(1)
    
    # Ingest into ChromaDB
    terra.ingest_templates(force=args.reingest)
    
    # Handle commands
    if args.list:
        terra.list_templates()
    elif args.query:
        terra.query(args.query)
    else:
        print("💬 Interactive mode - Enter your Terraform template queries\n")
        print("Examples:")
        print("  • I need a VPC with firewall rules")
        print("  • How do I create a database?")
        print("  • What template for a load balancer?")
        print("  • Show me how to store files in GCP\n")
        
        while True:
            try:
                query = input("Query (or 'quit' to exit): ").strip()
                if query.lower() in ['quit', 'exit', 'q']:
                    print("\n👋 Goodbye!\n")
                    break
                if query:
                    terra.query(query)
                    print()
            except KeyboardInterrupt:
                print("\n\n👋 Goodbye!\n")
                break


if __name__ == "__main__":
    main()
