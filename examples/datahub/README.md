# DataHub Trino Ingestion Example

This folder contains an example DataHub ingestion recipe for extracting metadata and lineage from Trino.

## File

- trino-to-datahub.yml: sample DataHub ingestion recipe using the Trino source

## Usage

1. Install the ingestion plugin:
   pip install 'acryl-datahub[trino]'
2. Adjust hostnames, credentials, and catalog names.
3. Run the recipe with DataHub CLI.

## Important

This DataHub integration is separate from Ranger policy enforcement.
Ranger controls authorization inside Trino.
DataHub ingests Trino metadata and lineage into the DataHub catalog.
