#!/usr/bin/env bash
set -euo pipefail

CTX=kind-fabric
NS=fabric
HERE="$(cd "$(dirname "$0")" && pwd)"
CHART="$HERE/../fabric-peer"
TN="$HERE/../../../test-network"
ART="$HERE/artifacts"
k() { kubectl --context "$CTX" -n "$NS" "$@"; }

echo "== cluster + namespace =="
kind get clusters | grep -qx fabric || kind create cluster --name fabric
for img in orderer peer tools; do kind load docker-image "hyperledger/fabric-$img:latest" --name fabric; done
k get ns "$NS" >/dev/null 2>&1 || kubectl --context "$CTX" create namespace "$NS"

echo "== stage crypto (MSP tarballs + TLS + genesis) =="
ORG="$TN/organizations"
ORD="$ORG/ordererOrganizations/example.com/orderers/orderer.example.com"
P1="$ORG/peerOrganizations/org1.example.com/peers/peer0.org1.example.com"
P2="$ORG/peerOrganizations/org2.example.com/peers/peer0.org2.example.com"
A1="$ORG/peerOrganizations/org1.example.com/users/Admin@org1.example.com"
A2="$ORG/peerOrganizations/org2.example.com/users/Admin@org2.example.com"
rm -rf "$ART"; mkdir -p "$ART"
tar -czf "$ART/orderer-msp.tar.gz"    -C "$ORD/msp" .
tar -czf "$ART/peer0-org1-msp.tar.gz" -C "$P1/msp" .
tar -czf "$ART/peer0-org2-msp.tar.gz" -C "$P2/msp" .
tar -czf "$ART/admin-org1-msp.tar.gz" -C "$A1/msp" .
tar -czf "$ART/admin-org2-msp.tar.gz" -C "$A2/msp" .
for pair in "orderer:$ORD" "peer0-org1:$P1" "peer0-org2:$P2"; do
  mkdir -p "$ART/tls-${pair%%:*}"; cp "${pair##*:}"/tls/{server.crt,server.key,ca.crt} "$ART/tls-${pair%%:*}/"
done
cp "$TN/channel-artifacts/mychannel.block" "$ART/mychannel.block"

echo "== secrets =="
for n in orderer peer0-org1 peer0-org2 admin-org1 admin-org2; do
  k create secret generic "${n}-msp" --from-file=msp.tar.gz="$ART/${n}-msp.tar.gz" --dry-run=client -o yaml | k apply -f -
done
for n in orderer peer0-org1 peer0-org2; do
  k create secret generic "${n}-tls" --from-file="$ART/tls-${n}" --dry-run=client -o yaml | k apply -f -
done
k create secret generic channel-genesis --from-file=mychannel.block="$ART/mychannel.block" --dry-run=client -o yaml | k apply -f -

echo "== orderer =="
k apply -f "$HERE/orderer.yaml"
k wait --for=condition=ready pod -l app=orderer --timeout=120s

echo "== peers (helm) =="
helm --kube-context "$CTX" upgrade --install peer0-org1 "$CHART" -n "$NS" -f "$HERE/values-org1.yaml"
helm --kube-context "$CTX" upgrade --install peer0-org2 "$CHART" -n "$NS" -f "$HERE/values-org2.yaml"
k wait --for=condition=ready pod -l app=peer0-org1 --timeout=120s
k wait --for=condition=ready pod -l app=peer0-org2 --timeout=120s

echo "== cli =="
k apply -f "$HERE/cli.yaml"
k wait --for=condition=ready pod/cli --timeout=120s

echo "== orderer joins mychannel =="
k exec cli -- osnadmin channel join --channelID mychannel \
  --config-block /crypto/genesis/mychannel.block -o orderer.example.com:7053 \
  --ca-file /crypto/orderer-tls/ca.crt \
  --client-cert /crypto/orderer-tls/server.crt --client-key /crypto/orderer-tls/server.key

echo "== peers join mychannel =="
k exec cli -- sh -c 'export CORE_PEER_LOCALMSPID=Org1MSP CORE_PEER_MSPCONFIGPATH=/crypto/org1-admin \
  CORE_PEER_ADDRESS=peer0.org1.example.com:7051 CORE_PEER_TLS_ENABLED=true \
  CORE_PEER_TLS_ROOTCERT_FILE=/crypto/peer0-org1-tls/ca.crt; peer channel join -b /crypto/genesis/mychannel.block'
k exec cli -- sh -c 'export CORE_PEER_LOCALMSPID=Org2MSP CORE_PEER_MSPCONFIGPATH=/crypto/org2-admin \
  CORE_PEER_ADDRESS=peer0.org2.example.com:9051 CORE_PEER_TLS_ENABLED=true \
  CORE_PEER_TLS_ROOTCERT_FILE=/crypto/peer0-org2-tls/ca.crt; peer channel join -b /crypto/genesis/mychannel.block'

echo "== verify =="
k exec cli -- sh -c 'export CORE_PEER_LOCALMSPID=Org1MSP CORE_PEER_MSPCONFIGPATH=/crypto/org1-admin \
  CORE_PEER_ADDRESS=peer0.org1.example.com:7051 CORE_PEER_TLS_ENABLED=true \
  CORE_PEER_TLS_ROOTCERT_FILE=/crypto/peer0-org1-tls/ca.crt; peer channel list'
