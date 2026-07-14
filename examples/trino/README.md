# Trino Integration Example

These files are example Trino-side Ranger plugin configuration.

## Files

- access-control.properties: enable the Ranger access control plugin in Trino
- core-site.xml: minimal Hadoop config used by the Ranger plugin
- ranger-trino-security.xml: Ranger Admin connection and plugin behavior
- ranger-trino-audit.xml: audit output settings
- ranger-policymgr-ssl.xml: placeholder SSL settings for one-way or two-way TLS

## Usage

Mount these files into your Trino coordinator, for example under /etc/trino/ranger.
Then point Trino to access-control.properties from your coordinator config.

## Important

- The Ranger service name in these examples is trino-dev.
- Create a matching Trino service in Ranger Admin and attach policies to it.
- The policy REST URL is set to http://ranger-admin:6080 for this demo stack.
- For production, replace hostnames, credentials, and TLS settings.

## Example Policies

Example Ranger policies for Trino are provided in [examples/ranger-policies/trino-policy-examples.yaml](examples/ranger-policies/trino-policy-examples.yaml).

These include:

- required query execution policies
- required self-impersonation policies
- example read/write policies for demo schemas
- optional system information policies
- optional row filter and column masking examples
