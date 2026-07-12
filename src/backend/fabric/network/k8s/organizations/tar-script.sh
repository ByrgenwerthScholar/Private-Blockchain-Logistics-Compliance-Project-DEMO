#!/bin/bash

NAMESPACE="fabric"
BASE_DIR="peerOrganizations"

for i in {1..20}; do
  ORG="org${i}"
  ORG_DIR="${BASE_DIR}/${ORG}.example.com"
  MSP_DIR="${ORG_DIR}/msp"
  TARBALL="${ORG}-msp.tar.gz"
  SECRET_NAME="${ORG}-msp-secret"

  if [ -d "$MSP_DIR" ]; then
    echo "Processing MSP for ${ORG} at ${MSP_DIR}..."
    # Create tarball from the contents of the msp directory
    tar -czf "${TARBALL}" -C "${MSP_DIR}" .
    
    # Create or update the Kubernetes secret using the tarball
    kubectl create secret generic "${SECRET_NAME}" \
      --from-file="${TARBALL}" \
      -n ${NAMESPACE} \
      --dry-run=client -o yaml | kubectl apply -f -
    
    # Optionally, remove the tarball after creating the secret
    rm "${TARBALL}"
  else
    echo "MSP directory ${MSP_DIR} not found. Skipping ${ORG}."
  fi
done

echo "MSP secrets creation/update completed for org1 through org20."
