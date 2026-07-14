# Ranger Policy Examples

This folder contains example Ranger policy templates for the Trino service used in this repository.

## Files

- trino-policy-examples.yaml: editable policy examples for creating Trino policies in the Ranger UI

## Service Name

These examples assume your Ranger Trino service is named `trino-dev`.

## Notes

- These examples are templates, not a direct Ranger export/import payload.
- Replace demo users, groups, catalogs, schemas, and tables with your real values.
- Start with query execution and self-impersonation policies first.
- Then add table access, system information, row filters, and masking policies.
