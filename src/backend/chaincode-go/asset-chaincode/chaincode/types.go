package chaincode

import (
	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)


type Proposal struct {
	ID        string `json:"id"`
	Date      string `json:"date"`
	AssetID   string `json:"assetId"`
	Seller    string `json:"seller"`
	Buyer     string `json:"buyer"`
	Model     string `json:"model"`
	Size      string `json:"size"`
	Accepted  bool   `json:"accepted"`
	AssetHash string `json:"assetHash"`
}


type Asset struct {
	ID          string `json:"id"`
	Model       string `json:"model"`
	Size        string   `json:"size"`
	Accumulator string `json:"accumulator"`
}


type History struct {
	ID     string `json:"id"`
	Type  string `json:"type"`
	Record interface{} `json:"record"`
}


type AddRecord struct {
	AssetID string `json:"assetId"`
	Org    string `json:"org"`
	Date   string `json:"date"`
}


type TransactionRecord struct {
	FromOrg string `json:"fromOrg"`
	ToOrg   string `json:"toOrg"`
	Model   string `json:"model"`
	Size    string    `json:"size"`
	Date    string `json:"date"`
	Verified bool  `json:"verified"`
}

type DeleteRecord struct {
	ID   string `json:"id"`
	Org  string `json:"org"`
	Date string `json:"date"`
}

type ProposalGetter interface {
	GetProposal(ctx contractapi.TransactionContextInterface, id string) (*Proposal, error)
}

type ProposalMatcher interface {
	ProposalsMatch(ctx contractapi.TransactionContextInterface, id, seller, buyer string) (bool, error)
}

type AssetVerifier interface {
	VerifyAssetProperties(ctx contractapi.TransactionContextInterface, assetID, user, assetHash string) (bool, error)
}

type ProposalVerifier interface {
	VerifyProposalProperties(ctx contractapi.TransactionContextInterface, proposalID, seller, buyer string) (bool, error)
}

type PrivateDataWriter interface {
	PutPrivateData(ctx contractapi.TransactionContextInterface, collection, key string, data interface{}) error
}