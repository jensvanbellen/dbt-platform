"""
Generate a CSV seed file containing leaf dbt models (models with no downstream dependencies).

This script:
1. Parses dbt manifest.json to find leaf models
2. Filters models to analytics_reporting and analytics_metrics schemas
3. Outputs a CSV seed file for use in dbt models
"""

import json
import csv
import os


def get_leaf_models_from_manifest(manifest_path='target/manifest.json'):
    """Parse dbt manifest to identify leaf models in target schemas."""
    with open(manifest_path) as f:
        manifest = json.load(f)

    # Extract all model nodes and their dependencies
    nodes = manifest['nodes']
    dependencies = {
        k: v['depends_on']['nodes']
        for k, v in nodes.items()
        if k.startswith('model.') and v.get('resource_type') == 'model'
    }

    # Filter to target schemas only - any schema starting with 'analytics_'
    filtered_dependencies = {
        k: v for k, v in dependencies.items()
        if nodes[k].get('schema', '').lower().startswith('analytics_')
    }

    # Collect all models that are dependencies of other models (within target schemas)
    all_downstreams = set()
    for deps in filtered_dependencies.values():
        schema_scoped_deps = [dep for dep in deps if dep in filtered_dependencies]
        all_downstreams.update(schema_scoped_deps)

    # Find leaf models (models with no downstream dependencies)
    leaf_model_ids = [
        k for k in filtered_dependencies
        if k not in all_downstreams
    ]

    # Extract model names and convert to uppercase for Snowflake
    leaf_models = [
        nodes[k]['name'].upper()
        for k in leaf_model_ids
    ]
    return leaf_models


def create_seed_csv(leaf_models, output_path='seeds/leaf_models.csv'):
    """Create CSV seed file with leaf models."""
    # Ensure the seeds directory exists
    os.makedirs(os.path.dirname(output_path), exist_ok=True)

    with open(output_path, 'w', newline='') as csvfile:
        writer = csv.writer(csvfile)

        # Write header
        writer.writerow(['table_name'])

        # Write leaf models
        for model in sorted(leaf_models):
            writer.writerow([model])


def main():
    try:
        # Get models with no downstream dependencies
        leaf_models = get_leaf_models_from_manifest('target/manifest.json')

        if not leaf_models:
            print("No leaf models found in target schemas.")
            return

        # Create CSV seed file
        create_seed_csv(leaf_models)

    except FileNotFoundError:
        print("Error: manifest.json file not found.")
    except Exception as e:
        print(f"Error: {str(e)}")


if __name__ == "__main__":
    main()
