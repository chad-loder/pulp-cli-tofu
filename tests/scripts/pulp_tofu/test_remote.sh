#!/bin/bash

set -eu

# shellcheck source=tests/scripts/config.source
. "$(dirname "$(dirname "$(realpath "$0")")")/config.source"

ENTITIES_NAME="test_tofu_remote"

KEYRING_HREF=""

cleanup() {
  pulp tofu remote destroy --name "${ENTITIES_NAME}" || true
  if [ -n "${KEYRING_HREF}" ]; then
    pulp debug openapi call --id repositories_core_openpgp_keyring_delete \
      --parameter "open_p_g_p_keyring_href=${KEYRING_HREF}" || true
  fi
}
trap cleanup EXIT

expect_fail pulp tofu remote create --name "${ENTITIES_NAME}"

expect_succ pulp tofu remote create --name "${ENTITIES_NAME}" --url "$TOFU_REGISTRY_URL" \
  --include "registry.opentofu.org/hashicorp/*" --metadata-ttl 600
[[ "$(echo "$OUTPUT" | jq -r .policy)" == "on_demand" ]]
[[ "$(echo "$OUTPUT" | jq -r '.includes[0]')" == "registry.opentofu.org/hashicorp/*" ]]

expect_succ pulp tofu remote update --name "${ENTITIES_NAME}" --exclude "*/hashicorp/aws" \
  --require-signatures
expect_succ pulp tofu remote show --name "${ENTITIES_NAME}"
[[ "$(echo "$OUTPUT" | jq -r '.excludes[0]')" == "*/hashicorp/aws" ]]
[[ "$(echo "$OUTPUT" | jq -r .require_signatures)" == "true" ]]

expect_succ pulp tofu remote update --name "${ENTITIES_NAME}" \
  --include "registry.opentofu.org/hashicorp/aws ~> 6.0" --exclude "*/hashicorp/aws 6.3.0"
expect_succ pulp tofu remote show --name "${ENTITIES_NAME}"
[[ "$(echo "$OUTPUT" | jq -r '.includes[0]')" == "registry.opentofu.org/hashicorp/aws ~> 6.0" ]]
[[ "$(echo "$OUTPUT" | jq -r '.excludes[0]')" == "*/hashicorp/aws 6.3.0" ]]
expect_fail pulp tofu remote update --name "${ENTITIES_NAME}" \
  --include "registry.opentofu.org/hashicorp/aws ~> v6"

# pulp-cli has no keyring commands.
expect_succ pulp debug openapi call --id repositories_core_openpgp_keyring_create \
  --body "{\"name\": \"${ENTITIES_NAME}\"}"
KEYRING_HREF="$(echo "$OUTPUT" | jq -r .pulp_href)"
expect_succ pulp tofu remote update --name "${ENTITIES_NAME}" --keyring "${KEYRING_HREF}"
expect_succ pulp tofu remote show --name "${ENTITIES_NAME}"
[[ "$(echo "$OUTPUT" | jq -r .keyring)" == "${KEYRING_HREF}" ]]
expect_succ pulp tofu remote update --name "${ENTITIES_NAME}" --keyring ""
expect_succ pulp tofu remote show --name "${ENTITIES_NAME}"
[[ "$(echo "$OUTPUT" | jq -r .keyring)" == "null" ]]

expect_succ pulp tofu remote list --limit 1000
[[ "$(echo "$OUTPUT" | jq --arg n "${ENTITIES_NAME}" '[.[] | select(.name == $n)] | length')" == "1" ]]

expect_succ pulp tofu remote destroy --name "${ENTITIES_NAME}"
