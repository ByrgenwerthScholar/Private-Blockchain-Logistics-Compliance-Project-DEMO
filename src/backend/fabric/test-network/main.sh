#!/bin/bash
set -e
CHANNEL_NAME="mychannel"
CC_NAME="ledger" # Adjust if necessary based on your chaincode name
ORDERER_CA="${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem"

function setPATH() {
  export PATH=${PWD}/../bin:$PATH
  export FABRIC_CFG_PATH=$PWD/../config/
}
function setOrg1Peer() {
  export CORE_PEER_TLS_ENABLED=true
  export CORE_PEER_LOCALMSPID="Org1MSP"
  export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt
  export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
  export CORE_PEER_ADDRESS=localhost:7051
}
setPATH
setOrg1Peer
peer channel fetch config config_block.pb -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com -c mychannel --tls --cafile "$ORDERER_CA"



exit 0
./network.sh down
export CORE_CHAINCODE_LOGGING_LEVEL=DEBUG
export CORE_CHAINCODE_LOGGING_SHIM=DEBUG
./network.sh up createChannel -c mychannel

./network.sh deployCC -ccn ledger -ccp ../../chaincode-go/asset-chaincode -ccl go -ccep "OR('Org1MSP.peer','Org2MSP.peer')"
./network.sh deployCC -ccn crypto -ccp ../../chaincode-go/crypto-chaincode -ccl go -ccep "OR('Org1MSP.peer','Org2MSP.peer')"

# sleep 3

# TESTING 

CHANNEL_NAME="mychannel"
CC_NAME="ledger" # Adjust if necessary based on your chaincode name
ORDERER_CA="${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem"

function setPATH() {
  export PATH=${PWD}/../bin:$PATH
  export FABRIC_CFG_PATH=$PWD/../config/
}

function setOrg1Peer() {
  export CORE_PEER_TLS_ENABLED=true
  export CORE_PEER_LOCALMSPID="Org1MSP"
  export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt
  export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
  export CORE_PEER_ADDRESS=localhost:7051
}

# # Set environment variables for Org2
function setOrg2Peer() {
  export CORE_PEER_TLS_ENABLED=true
  export CORE_PEER_LOCALMSPID="Org2MSP"
  export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt
  export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
  export CORE_PEER_ADDRESS=localhost:9051
}



# echo "=== Step 1: Add Organization Org1MSP ==="
setPATH
setOrg1Peer

# ASSET_DATA=$(echo -n "{\"model\":\"Asset1\",\"size\":\"400\"}" | base64 | tr -d \\n)
# echo "=== Step 2: Add Asset ==="
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com \
#   --tls --cafile "$ORDERER_CA" \
#   -C $CHANNEL_NAME -n $CC_NAME \
#   -c '{"function":"AddAsset","Args":[]}' \
#   --transient "{\"asset\":\"$ASSET_DATA\"}" \
#   --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"
# sleep 3

# ASSET_ID="Aa2b86e74e5c971cc99729cb4bf6f41ccf5e77322d0910d3363a12ccb23010343" 
# ACCUMULATOR="0e9f7e196c5786e78a4db7afac6bb350a88ef868edab752cf5ad78bb11d93c6f087be9a3924dd8bf64b3d4cc441b6cba0db26983cbe302afbdeb66af8aa788ea"
# ASSET=$(echo -n "{\"id\":\"$ASSET_ID\",\"model\":\"Asset1\",\"size\":\"400\",\"accumulator\":\"$ACCUMULATOR\"}" | base64 | tr -d '\n')
# BUYER_MSP=$(echo -n "Org2MSP" | base64 | tr -d '\n')

# echo "=== Step 2: Init Transfer Asset ==="
# peer chaincode invoke \
#   -o localhost:7050 \
#   --ordererTLSHostnameOverride orderer.example.com \
#   --tls --cafile "$ORDERER_CA" \
#   -C $CHANNEL_NAME -n $CC_NAME \
#   -c "{\"function\":\"InitTransaction\",\"Args\":[]}" \
#   --transient "{\"asset\":\"$ASSET\", \"msp\":\"$BUYER_MSP\"}" \
#   --peerAddresses localhost:7051 --tlsRootCertFiles "${CORE_PEER_TLS_ROOTCERT_FILE}" \
#   --peerAddresses localhost:9051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"

# sleep 3

# echo "=== Step 3: Query Proposal ==="
# setOrg2Peer
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllProposals","Args":[]}'
# PROPOSAL_ID="Pe75d09df97a12d5c5e9dea5e7624974afc031e9927f0e25c52b00a3ccaa01a9e"

# sleep 3


# echo "=== Step 4: Accept Proposal ==="
# peer chaincode invoke \
#   -o localhost:7050 \
#   --ordererTLSHostnameOverride orderer.example.com \
#   --tls --cafile "$ORDERER_CA" \
#   -C "$CHANNEL_NAME" -n "$CC_NAME" \
#   -c "{\"function\":\"AcceptProposal\",\"Args\":[\"$PROPOSAL_ID\"]}" \
#   --peerAddresses localhost:9051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"
  
# sleep 3

# echo "=== Step 5: Transfer Asset ==="
# setOrg1Peer
# # Fetch the accepted proposal details
# echo "Fetching Proposal Details for Proposal ID: $PROPOSAL_ID"
# PROPOSAL_QUERY_DETAIL=$(peer chaincode query -C "$CHANNEL_NAME" -n "$CC_NAME" -c "{\"function\":\"GetProposal\",\"Args\":[\"$PROPOSAL_ID\"]}")
# echo "Org1 Proposal Query Output:"
# echo "$PROPOSAL_QUERY_DETAIL"
# if [[ "$PROPOSAL_QUERY_DETAIL" == *"does not exist"* ]]; then
#     echo "Error: Proposal ID $PROPOSAL_ID does not exist."
#     exit 1
# fi

# ENCODED_PROPOSAL=$(echo -n "$PROPOSAL_QUERY_DETAIL" | base64 | tr -d '\n')
# peer chaincode invoke \
#   -o localhost:7050 \
#   --ordererTLSHostnameOverride orderer.example.com \
#   --tls --cafile "$ORDERER_CA" \
#   -C "$CHANNEL_NAME" -n "$CC_NAME" \
#   -c "{\"function\":\"TransferAsset\",\"Args\":[]}" \
#   --transient "{\"asset\":\"$ASSET\",\"proposal\":\"$ENCODED_PROPOSAL\"}" \
#   --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" \
#   --peerAddresses localhost:9051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"
  
# sleep 3
# echo "=== Step 6: Query Org1 Assets ==="
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllAssets","Args":[]}'
# sleep 3
# echo "=== Step 7: Query Org2 Assets ==="
# setOrg2Peer
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllAssets","Args":[]}'
# sleep 3
# echo "=== Step 8: Reset Ledger ==="
# setOrg1Peer
# peer chaincode invoke \
#   -o localhost:7050 \
#   --ordererTLSHostnameOverride orderer.example.com \
#   --tls --cafile "$ORDERER_CA" \
#   -C "$CHANNEL_NAME" -n "$CC_NAME" \
#   -c "{\"function\":\"ResetLedger\",\"Args\":[]}" \
#   --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" \
#   --peerAddresses localhost:9051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"
# sleep 3
# echo "=== Step 9: Query Org1 Assets ==="
echo "Org1:"
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllAssets","Args":[]}'
echo "Org2:"
# sleep 3
# echo "=== Step 10: Query Org2 Assets ==="
# setOrg2Peer
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllAssets","Args":[]}'
# sleep 3
# echo "=== Step 11: Query Org1 Proposals ==="
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllProposals","Args":[]}'
# sleep 3
# echo "=== Step 12: Query Org2 Proposals ==="
# setOrg2Peer
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllProposals","Args":[]}'
# sleep 3
# echo "=== Step 11: Query Org1 Histories ==="
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllHistories","Args":[]}'
# sleep 3
# echo "=== Step 12: Query Org2 Histories ==="
# setOrg2Peer
# peer chaincode query -C $CHANNEL_NAME -n $CC_NAME -c '{"function":"GetAllHistories","Args":[]}'


# InitLedger
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"InitLedger","Args":[]}' --peerAddresses localhost:11051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/tls/ca.crt" --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"
# AddProposal
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"AddProposal","Args":[]}' --peerAddresses localhost:11051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org3.example.com/peers/peer0.org3.example.com/tls/ca.crt" --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"
# GetProposal
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"GetRawPrivateData","Args":[]}'
# GetAllAssets
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"GetAllAssets","Args":[]}'
# GetAllProposals
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"GetAllProposals","Args":[]}'
# AddAsset
# TODO Error: endorsement failure during invoke. response: status:500 message:"failed to unmarshal asset JSON: unexpected end of JSON input" 
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"AddAsset","Args":[]}' --transient "{\"asset\":\"$NEW_ASSET_DETAILS\"}"
# InitTransaction
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"InitTransaction","Args":["Org2MSP"]}' --transient "{\"asset\":\"$ASSET_DETAILS\"}" --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" --peerAddresses localhost:9051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"
# AcceptProposal
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"AcceptProposal","Args":["P67f22e0acff3e579470873cd74c9bd7f686514ba94784a79bf591cb84e44345b"]}' --transient "{\"asset\":\"$ASSET_DETAILS\"}"
# TransferAsset
# peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.example.com --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" -C mychannel -n ledger -c '{"function":"TransferAsset","Args":[]}' --transient "{\"asset\":\"$ASSET_DETAILS\",\"proposal\":\"$PROPOSAL_DETAILS\"}" --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt" --peerAddresses localhost:9051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt"

# crypto 

# peer chaincode invoke -o localhost:7050 \
#   --ordererTLSHostnameOverride orderer.example.com \
#   --tls --cafile "${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem" \
#   -C mychannel -n crypto \
#   -c '{"function":"createNewAccumulator","Args":[""]}' \
#    --peerAddresses localhost:7051 --tlsRootCertFiles "${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt"

# export NEW_ASSET_DETAILS=$(echo -n "{\"model\":\"Intel Atom Z2760\",\"size\":\"1000\"}" | base64 | tr -d \\n)
# export ASSET_DETAILS=$(echo -n "{\"id\":\"A283a584c10ede0bc92953f009941f3072ff3dddf5f1aed2c31369b999fe7f23f\",\"model\":\"Intel Atom Z2760\",\"size\":1000}" | base64 | tr -d \\n)
# export PROPOSAL_DETAILS=$(echo -n "{\"accepted\":true,\"assetId\":\"A283a584c10ede0bc92953f009941f3072ff3dddf5f1aed2c31369b999fe7f23f\",\"buyer\":\"Org2MSP\",\"date\":\"2024-05-20T21:55:37.606Z\",\"id\":\"P67f22e0acff3e579470873cd74c9bd7f686514ba94784a79bf591cb84e44345b\",\"model\":\"Intel Atom Z2760\",\"seller\":\"Org1MSP\",\"size\":1000}" | base64 | tr -d \\n)
# export PATH=${PWD}/../bin:$PATH
# export FABRIC_CFG_PATH=$PWD/../config/

# export CORE_PEER_TLS_ENABLED=true
# export CORE_PEER_LOCALMSPID="Org1MSP"
# export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls/ca.crt
# export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
# export CORE_PEER_ADDRESS=localhost:7051

# export CORE_PEER_TLS_ENABLED=true
# export CORE_PEER_LOCALMSPID="Org2MSP"
# export CORE_PEER_TLS_ROOTCERT_FILE=${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls/ca.crt
# export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
# export CORE_PEER_ADDRESS=localhost:9051

