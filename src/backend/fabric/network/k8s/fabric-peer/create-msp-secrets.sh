#!/bin/bash
# This script creates or updates a Kubernetes secret for each org's MSP.
# Make sure you have a file named "orgs.txt" in the same directory, containing one org name per line.

NAMESPACE="fabric"
CONFIG_DIR="../organizations/peerOrganizations"
SECRET_SUFFIX="-msp-secret"

if [ ! -f orgs.txt ]; then
  echo "File orgs.txt not found. Please create it with one org name per line (e.g., org1)."
  exit 1
fi

for ORG in $(cat orgs.txt); do
  MSP_PATH="${CONFIG_DIR}/${ORG}.example.com/msp"
  
  if [ ! -d "${MSP_PATH}" ]; then
    echo "MSP directory not found for ${ORG} at ${MSP_PATH}. Skipping..."
    continue
  fi
  
  SECRET_NAME="${ORG}${SECRET_SUFFIX}"
  echo "Creating/updating secret for ${ORG}: ${SECRET_NAME} from MSP at ${MSP_PATH}"
  
  # Create the secret using --dry-run and then apply it.
  kubectl create secret generic ${SECRET_NAME} \
    --from-file=msp=${MSP_PATH} \
    -n ${NAMESPACE} \
    --dry-run=client -o yaml | kubectl apply -f -
done

echo "MSP secrets created/updated."
