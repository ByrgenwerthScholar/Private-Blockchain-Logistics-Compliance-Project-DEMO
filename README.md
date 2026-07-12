# Distributed Logistics Compliance Platform

A permissioned network for tracking high-value technology assets as they move between
companies, built on Hyperledger Fabric. Each asset's details stay private to the
organizations involved in a transfer, while the rest of the network only sees a hash.
A Node.js API and an Electron desktop app drive the workflow.

## How it works

The system runs as a set of services:

- An ordering service and two peer organizations (Org1, Org2) form the Fabric network.
- Go chaincode (`ledger`) handles assets, transfer proposals, acceptance, transfers, and history.
- A second chaincode (`crypto`) provides cryptographic accumulator functions that `ledger` calls.
- An Express API talks to the network through the Fabric Gateway and exposes per-org HTTP routes.
- Chaincode emits events on state changes, and the API forwards them to the UI over WebSockets.
- A React UI, wrapped in Electron, steps through the demo.

Asset data is never written to the shared ledger. It is passed in as transient data and
stored in each organization's private data collection. Only a hash is visible network-wide,
which lets one organization verify another's data without seeing it.

```
Electron + React UI
        |
Express API (per-org routes, WebSocket events)
        |
Fabric Gateway
        |
peer0.org1 / peer0.org2  <-->  ordering service (Raft)
        |
ledger chaincode  -->  crypto chaincode
        |
private data collections + LevelDB
```

## Asset transfer flow

1. `AddAsset` stores the asset in the seller's private collection and attaches an accumulator from the `crypto` chaincode.
2. `InitTransaction` creates a proposal and emits an event for the buyer.
3. `AcceptProposal` marks the proposal accepted.
4. `CheckProposalAccepted` and `GetPrivateDataHash` let each side verify without exposing data.
5. `TransferAsset` moves the private record from seller to buyer, records history, and emits a completion event.

## Tech stack

- Hyperledger Fabric v2.5 (Raft ordering, two peer organizations)
- Go chaincode (`fabric-contract-api-go`)
- Node.js, Express, `@hyperledger/fabric-gateway`, `ws`
- React, Redux Toolkit, MUI, webpack, Electron
- LevelDB for state
- Docker Compose for the network, plus a Helm chart for Kubernetes 

## Project structure

```
src/
  backend/
    chaincode-go/
      asset-chaincode/   ledger chaincode (assets, proposals, transfers, history) + tests
      crypto-chaincode/  accumulator functions
    express/             API: per-org routes, Fabric Gateway, WebSocket events
    fabric/
      bin/               Fabric binaries
      test-network/      Docker network and network.sh
      network/k8s/       Helm chart and Kubernetes manifests
  frontend/              React UI
  electron/              desktop shell that runs the backend and loads the UI
```

## Prerequisites

- Docker
- Go 1.22
- Node.js 20 or newer
- Fabric 2.5 binaries (included in `src/backend/fabric/bin`)
- For Kubernetes: kind, kubectl, helm

## Running it

Start the network and deploy the chaincode:

```bash
cd src/backend/fabric/test-network
export PATH=${PWD}/../bin:$PATH
export FABRIC_CFG_PATH=${PWD}/../config
./network.sh up createChannel -c mychannel
./network.sh deployCC -ccn ledger -ccp ../../chaincode-go/asset-chaincode  -ccl go -ccep "OR('Org1MSP.peer','Org2MSP.peer')"
./network.sh deployCC -ccn crypto -ccp ../../chaincode-go/crypto-chaincode -ccl go -ccep "OR('Org1MSP.peer','Org2MSP.peer')"
```

Run the app from the repo root:

```bash
npm install
npm start
```

`npm start` builds the backend, starts it on port 3000, and opens the Electron window.

## Checking it works

```bash
docker ps                                   # orderer, two peers, and chaincode containers
curl http://localhost:3000/                 # returns 200
curl -X POST http://localhost:3000/Org1MSP/addnew \
  -H 'Content-Type: application/json' -d '{"name":"Asset1","size":"400"}'
curl http://localhost:3000/Org1MSP/getall   # the asset plus a history record
```

## Docker and Kubernetes

The network can run two ways.

**Docker Compose.** The Fabric test network brings up the orderer, both peers, and the
chaincode containers through `network.sh` (see Running it above). This is what the app
connects to.

**Kubernetes.** A Helm chart in `src/backend/fabric/network/k8s` deploys the same network to a
local kind cluster: the orderer and both peers run as pods, a channel is created, and both
peers join it. Getting Fabric onto Kubernetes needed a few specific things:

- The orderer uses the channel participation API (`osnadmin channel join`) rather than the older
  system channel, which recent Fabric releases removed.
- Each service gets a fixed ClusterIP, and pods map the certificate hostnames to those IPs with
  `hostAliases`, so TLS matches without regenerating any certificates.
- Each organization's MSP is loaded as a Kubernetes Secret and unpacked into the pod by an init
  container, with TLS material mounted as a separate Secret.

Deploy it and check the pods:

```bash
cd src/backend/fabric/network/k8s/deploy
./deploy-tier1.sh
kubectl -n fabric get pods        # orderer + peer0-org1 + peer0-org2, all Running
kubectl -n fabric exec cli -- peer channel list   # mychannel, with both peers joined
```

Deploying the chaincode on Kubernetes (via Chaincode-as-a-Service) is the next step; for now
the chaincode runs on the Docker network.

## Tests

Go unit tests for the chaincode transaction logic are in `asset-chaincode/tests`, using
testify mocks of the Fabric stub and context. Run `go test ./...` from `asset-chaincode`.
The full multi-org flow is checked manually through the UI.

## Notes and limitations

- Runs on Fabric's local test network with cryptogen identities, not a production CA.
- State is stored in LevelDB. CouchDB is not used.
- The `crypto` chaincode implements accumulator create and add only. There are no zero-knowledge proofs yet.
- A third organization (Org3) exists as an auditor with a partial API.

## Accumulators and zero-knowledge proofs

Because asset details live in private collections, the network cannot see them. A compliance
system still needs to answer questions about that data, such as whether an asset was properly
registered or whether a set of transfers follows the rules, and it has to do that without
revealing the data itself.

A cryptographic accumulator is a step toward this. It compresses a set of values into one short
commitment and lets you later prove that a value belongs to the set. The `crypto` chaincode
builds an accumulator over the bn256 elliptic curve: `CreateNewAccumulator` starts an empty
accumulator, and `AddToAccumulator` hashes a piece of data to a curve point and adds it in. Each
asset carries an accumulator value created this way.

The intended next step is to pair the accumulator with zero-knowledge proofs, so an organization
can prove a statement about its private data, such as membership in an approved set or that a
trade matches a policy, without disclosing the data. That is also the basis for spotting
suspicious or under-the-table trade patterns across organizations while keeping the details
private. The proof side is not built yet. The accumulator create and add operations are the
starting point.

## Future Work

- **Chaincode functions to track illegal and under-the-table trade patterns**: Chaincode functions to automatically detect suspicious trade patterns. This will involve ZKPs and accumulators for persistent but private data.
