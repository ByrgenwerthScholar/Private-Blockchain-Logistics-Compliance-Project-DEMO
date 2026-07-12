#!/bin/bash
set -e

# Path to your orgs.yaml file
ORG_FILE="orgs.yaml"

# Ensure you have yq installed (https://github.com/mikefarah/yq)
# e.g., brew install yq on macOS or download the binary from GitHub.

# Loop over each organization in the orgs.yaml file.
ORG_COUNT=$(yq e '.orgs | length' "$ORG_FILE")
echo "Found $ORG_COUNT organizations in $ORG_FILE"

for (( i=0; i<ORG_COUNT; i++ ))
do
  orgName=$(yq e ".orgs[$i].orgName" "$ORG_FILE")
  mspId=$(yq e ".orgs[$i].mspId" "$ORG_FILE")
  orgDomain=$(yq e ".orgs[$i].orgDomain" "$ORG_FILE")
  peerPort=$(yq e ".orgs[$i].peerPort" "$ORG_FILE")
  certFile=$(yq e ".orgs[$i].tls.certFile" "$ORG_FILE")
  keyFile=$(yq e ".orgs[$i].tls.keyFile" "$ORG_FILE")
  rootCertFile=$(yq e ".orgs[$i].tls.rootCertFile" "$ORG_FILE")
  
  echo "Deploying peer for $orgName..."

  # Create a temporary values file for this organization.
  TEMP_VALUES="values-${orgName}.yaml"
  cat > "$TEMP_VALUES" <<EOF
orgName: ${orgName}
mspId: ${mspId}
orgDomain: ${orgDomain}
peerPort: ${peerPort}
tls:
  certFile: ${certFile}
  keyFile: ${keyFile}
  rootCertFile: ${rootCertFile}
EOF

  # Deploy the peer using Helm.
  # Use --namespace fabric and a unique release name per org.
  helm upgrade --install "peer0-${orgName}" . -f "$TEMP_VALUES" --namespace fabric
  
  echo "Peer for $orgName deployed."

  # Optionally remove the temporary values file if you don't need it anymore.
  rm "$TEMP_VALUES"
done

echo "All organizations deployed."
