package chaincode

import (
    "encoding/json"
    "fmt"
		"log"
    "time"
		"strings"
    "github.com/hyperledger/fabric-contract-api-go/contractapi"
)

type AssetTransferContract struct {
	contractapi.Contract
	PrivateDataWriter
	ProposalGetter
	ProposalMatcher
	AssetVerifier
  ProposalVerifier
}

func NewAssetTransferContract() *AssetTransferContract {
	contract := new(AssetTransferContract)
	contract.PrivateDataWriter = contract
	contract.ProposalGetter = contract
	contract.ProposalMatcher = contract
	contract.AssetVerifier = contract
	contract.ProposalVerifier = contract
	return contract
}

func (c *AssetTransferContract) InitTransaction(ctx contractapi.TransactionContextInterface) (*Proposal, error) {
    user, err := ctx.GetClientIdentity().GetMSPID()
    if err != nil {
        return nil, fmt.Errorf("failed to get client identity: %v", err)
    }

    assetMap, err := ctx.GetStub().GetTransient()
    if err != nil {
        return nil, fmt.Errorf("failed to get transient data: %v", err)
    }

    assetJSON, ok := assetMap["asset"]
    if !ok {
        return nil, fmt.Errorf("asset data not found in the transient map")
    }
    var asset Asset
    err = json.Unmarshal(assetJSON, &asset)
    if err != nil {
        return nil, fmt.Errorf("failed to unmarshal asset JSON: %v", err)
    }

    buyerMSP := string(assetMap["msp"])
    if buyerMSP == "" {
        return nil, fmt.Errorf("buyerMSP not found in the transient map")
    }

    timestamp, err := ctx.GetStub().GetTxTimestamp()
    if err != nil {
        return nil, fmt.Errorf("failed to get transaction timestamp: %v", err)
    }
    txDate := time.Unix(timestamp.Seconds, int64(timestamp.Nanos)).UTC().Format(time.RFC3339)

    assetHash, err := ctx.GetStub().GetPrivateDataHash("_implicit_org_"+user, asset.ID)
    if err != nil {
        return nil, fmt.Errorf("failed to get asset hash: %v", err)
    }

    newProposal := Proposal{
        ID:        "P" + GenerateHash(asset.ID),
        Date:      txDate,
        AssetID:   asset.ID,
        Seller:    user,
        Buyer:     buyerMSP,
        Model:     asset.Model,
        Size:      asset.Size,
        Accepted:  false,
        AssetHash: fmt.Sprintf("%x", assetHash),
    }

    ownerProposal := Proposal{
        ID:        "P" + GenerateHash(asset.ID),
        Date:      txDate,
        AssetID:   asset.ID,
        Seller:    user,
        Buyer:     buyerMSP,
        Model:     asset.Model,
        Size:      asset.Size,
        Accepted:  true,
        AssetHash: fmt.Sprintf("%x", assetHash),
    }

		var ownerMap map[string]interface{}
		b, _ := json.Marshal(ownerProposal)
		json.Unmarshal(b, &ownerMap)         
		sortedOwner := SortKeys(ownerMap)    // SortKeys now works as intended
		ownerProposalJSON, _ := json.Marshal(sortedOwner)

		var newMap map[string]interface{}
		b, _ = json.Marshal(newProposal)
		json.Unmarshal(b, &newMap)         
		sortedNew := SortKeys(newMap)    // SortKeys now works as intended
		newProposalJSON, _ := json.Marshal(sortedNew)
		
		fmt.Printf("[DEBUG] Owner Proposal: %s\n", string(ownerProposalJSON))
		fmt.Printf("[DEBUG] New Proposal: %s\n", string(newProposalJSON))

    err = ctx.GetStub().PutPrivateData("_implicit_org_"+user, ownerProposal.ID, ownerProposalJSON)
    if err != nil {
        return nil, err
    }
    err = ctx.GetStub().PutPrivateData("_implicit_org_"+buyerMSP, newProposal.ID, newProposalJSON)
    if err != nil {
        return nil, err
    }

    eventPayload := fmt.Sprintf("Trade proposal: %s, sent from %s.", newProposal.ID, user)
    ctx.GetStub().SetEvent("ProposalFor"+buyerMSP, []byte(eventPayload))

    return &ownerProposal, nil;
}

func (c *AssetTransferContract) AcceptProposal(ctx contractapi.TransactionContextInterface, id string) error {
    user, err := ctx.GetClientIdentity().GetMSPID()
    if err != nil {
        return fmt.Errorf("failed to get client identity: %v", err)
    }

    proposal, err := c.GetProposal(ctx, id)
    if err != nil {
        return err 
    }
    if proposal.Buyer != user {
        return fmt.Errorf("proposal %s can only be accepted by %s", id, proposal.Buyer)
    }

		// Checking that the asset was not changed since the proposal was created
    verified, err := c.VerifyAssetProperties(ctx, proposal.AssetID, proposal.Seller, proposal.AssetHash)
    if err != nil || !verified {
        return fmt.Errorf("asset verification failed")
    }

		proposal.Accepted = true
    propBytes, _ := json.Marshal(proposal)
		var propMap map[string]interface{}
		json.Unmarshal(propBytes, &propMap)

		
		sortedProp := SortKeys(propMap)

	
		proposalJSON, _ := json.Marshal(sortedProp)
    err = ctx.GetStub().PutPrivateData("_implicit_org_"+user, proposal.ID, proposalJSON)
    if err != nil {
        return err
    }

    eventPayload := fmt.Sprintf("Trade proposal: %s accepted by %s.", proposal.ID, user)
    ctx.GetStub().SetEvent("Proposal"+proposal.ID+"Accepted", []byte(eventPayload))

    return nil
}

func (c *AssetTransferContract) CheckProposalAccepted(ctx contractapi.TransactionContextInterface, proposalIdsJSON string) ([]string, error) {
	var proposalIds []string
	err := json.Unmarshal([]byte(proposalIdsJSON), &proposalIds)
	if err != nil {
			return nil, fmt.Errorf("failed to unmarshal proposal IDs: %v", err)
	}

	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	acceptedProposals := []string{}

	for _, id := range proposalIds {
			proposal, err := c.ProposalGetter.GetProposal(ctx, id)
			if err != nil {
					return nil, err
			}
			if proposal.Seller != user {
					return nil, fmt.Errorf("proposal %s can only be checked by %s", id, proposal.Seller)
			}
			if match, _ := c.ProposalMatcher.ProposalsMatch(ctx, proposal.ID, proposal.Seller, proposal.Buyer); match {
					acceptedProposals = append(acceptedProposals, proposal.ID)
			}
	}

	return acceptedProposals, nil
}


// TransferAsset transfers an asset based on a verified proposal.
func (c *AssetTransferContract) TransferAsset(ctx contractapi.TransactionContextInterface) error {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return fmt.Errorf("failed to get client identity: %v", err)
	}

	assetMap, err := ctx.GetStub().GetTransient()
	if err != nil {
			return fmt.Errorf("failed to get transient data: %v", err)
	}

	assetJSON := assetMap["asset"]
	var asset Asset
	err = json.Unmarshal(assetJSON, &asset)
	if err != nil {
			return fmt.Errorf("failed to unmarshal asset JSON: %v", err)
	}

	proposalJSON := assetMap["proposal"]
	var proposal Proposal
	err = json.Unmarshal(proposalJSON, &proposal)
	if err != nil {
			return fmt.Errorf("failed to unmarshal proposal JSON: %v", err)
	}

	if proposal.Seller != user {
			return fmt.Errorf("proposal %s can only be transferred by %s", proposal.ID, proposal.Seller)
	}


	assetVerified, err := c.AssetVerifier.VerifyAssetProperties(ctx, asset.ID, user, proposal.AssetHash)
	if err != nil || !assetVerified {
			return fmt.Errorf("asset verification failed: %v", err)
	}

	proposalVerified, err := c.ProposalVerifier.VerifyProposalProperties(ctx, proposal.ID, proposal.Seller, proposal.Buyer)
	if err != nil || !proposalVerified {
			return fmt.Errorf("proposal verification failed: %v", err)
	}

	timestamp, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
			return fmt.Errorf("failed to get transaction timestamp: %v", err)
	}
	txDate := time.Unix(timestamp.Seconds, int64(timestamp.Nanos)).UTC().Format(time.RFC3339)

	newHistory := History{
			ID: "H" + GenerateHash(proposal.AssetID),
			Type:    "transaction",
			Record: TransactionRecord{
					FromOrg: proposal.Seller,
					ToOrg:   proposal.Buyer,
					Model:   asset.Model,
					Size:    asset.Size,
					Date:    txDate,
					Verified: false,
			},
	}

	var newMap map[string]interface{}
	b, _ := json.Marshal(newHistory)
	json.Unmarshal(b, &newMap)         
	sortedNew := SortKeys(newMap)    
	newHistoryJSON, _ := json.Marshal(sortedNew)

	err = ctx.GetStub().PutPrivateData("_implicit_org_"+proposal.Seller, newHistory.ID, newHistoryJSON)
	if err != nil {
		return fmt.Errorf("failed to put private data: %v", err)
	}

	err = ctx.GetStub().PutPrivateData("_implicit_org_"+proposal.Buyer, newHistory.ID, newHistoryJSON)
	if err != nil {
		return fmt.Errorf("failed to put private data: %v", err)
	}
	
	err = ctx.GetStub().PutPrivateData("_implicit_org_"+proposal.Buyer, asset.ID, assetJSON)
	if err != nil {
		return fmt.Errorf("failed to put private data: %v", err)
	}
	fmt.Printf("Asset %s transferred to %s\n", asset.ID, proposal.Buyer)
	err = ctx.GetStub().DelPrivateData("_implicit_org_"+proposal.Seller, proposal.ID)
	if err != nil {
			return fmt.Errorf("failed to delete proposal from seller: %v", err)
	}
	fmt.Printf("Proposal %s deleted from %s\n", proposal.ID, proposal.Seller)
	err = ctx.GetStub().DelPrivateData("_implicit_org_"+proposal.Buyer, proposal.ID)
	if err != nil {
			return fmt.Errorf("failed to delete proposal from buyer: %v", err)
	}
	fmt.Printf("Proposal %s deleted\n", proposal.ID)
	err = ctx.GetStub().DelPrivateData("_implicit_org_"+proposal.Seller, proposal.AssetID)
	if err != nil {
			return fmt.Errorf("failed to delete asset from seller: %v", err)
	}
	fmt.Printf("Asset %s deleted from %s\n", proposal.AssetID, proposal.Seller)
	eventPayload := fmt.Sprintf("Asset: %s transferred to %s.", asset.ID, proposal.Buyer)
	ctx.GetStub().SetEvent("Transfer"+proposal.ID+"complete", []byte(eventPayload))

	return nil
}

func (c *AssetTransferContract) AddAsset(ctx contractapi.TransactionContextInterface) (*Asset, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	} 

	timestamp, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
			return nil, fmt.Errorf("failed to get transaction timestamp: %v", err)
	}
	txDate := time.Unix(timestamp.Seconds, int64(timestamp.Nanos)).UTC().Format(time.RFC3339)

	assetMap, err := ctx.GetStub().GetTransient()
	if err != nil {
			return nil, fmt.Errorf("failed to get transient data: %v", err)
	}

	assetJSON := assetMap["asset"]
	var asset Asset
	err = json.Unmarshal(assetJSON, &asset)
	if err != nil {
			return nil, fmt.Errorf("failed to unmarshal asset JSON: %v", err)
	}

	assetID := "A" + GenerateHash(asset.Model+asset.Size)

	response := ctx.GetStub().InvokeChaincode("crypto", [][]byte{[]byte("createNewAccumulator"), []byte("")}, "mychannel")
	if response.Status != 200 {
			return nil, fmt.Errorf("failed to invoke chaincode: %v", response.Message)
	}
	newAccumulator := string(response.Payload)

	newHistory := History{
			ID: "H" + GenerateHash(assetID),
			Type:   "add",
			Record: AddRecord{
					AssetID: assetID,
					Org:    user,
					Date:   txDate,
			},
	}
	jsonBytes, err := json.Marshal(newHistory)
    if err != nil {
        log.Fatalf("Error marshalling history: %v", err)
    }

	response = ctx.GetStub().InvokeChaincode("crypto", [][]byte{[]byte("addToAccumulator"), []byte(newAccumulator), []byte(jsonBytes)}, "mychannel")
	if response.Status != 200 {
			return nil, fmt.Errorf("failed to invoke chaincode: %v", response.Message)
	}
	updatedAccumulator := string(response.Payload)

	newAsset := Asset{
			ID:          assetID,
			Model:       asset.Model,
			Size:        asset.Size,
			Accumulator: updatedAccumulator,
	}
	newAssetJSON, _ := json.Marshal(SortKeys(newAsset))
	err = ctx.GetStub().PutPrivateData("_implicit_org_"+user, newAsset.ID, newAssetJSON)
	if err != nil {
			return nil, err
	}

	newHistoryJSON, _ := json.Marshal(SortKeys(newHistory))
	err = ctx.GetStub().PutPrivateData("_implicit_org_"+user, newHistory.ID, newHistoryJSON)
	if err != nil {
			return nil, err
	}

	return &newAsset, nil;
}

func (c *AssetTransferContract) DeleteAsset(ctx contractapi.TransactionContextInterface, id string) error {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return fmt.Errorf("failed to get client identity: %v", err)
	}

	timestamp, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
			return fmt.Errorf("failed to get transaction timestamp: %v", err)
	}
	txDate := time.Unix(timestamp.Seconds, int64(timestamp.Nanos)).UTC().Format(time.RFC3339)

	assetID := "A" + id[1:]
	newHistory := History {
    ID: "H" + GenerateHash(assetID),
		Type: "delete",
			Record: DeleteRecord {
					ID:   assetID,
					Org:  user,
					Date: txDate,
    	},
}

	newHistoryJSON, _ := json.Marshal(SortKeys(newHistory))
	err = ctx.GetStub().PutPrivateData("_implicit_org_"+user, newHistory.ID, newHistoryJSON)
	if err != nil {
			return err
	}

	err = ctx.GetStub().DelPrivateData("_implicit_org_"+user, assetID)
	if err != nil {
			return fmt.Errorf("failed to delete asset: %v", err)
	}

	return nil
}

// GetAll returns a JSON array of ALL objects
func (c *AssetTransferContract) GetAll(ctx contractapi.TransactionContextInterface) ([]map[string]interface{}, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
		return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	iterator, err := ctx.GetStub().GetPrivateDataByRange("_implicit_org_"+user, "A", "Z")
	if err != nil {
		return nil, fmt.Errorf("failed to get private data by range: %v", err)
	}


	results, err := GetAllResults(iterator)
	if err != nil {
		return nil, err
	}

	
	var objects []map[string]interface{}
	for _, resultStr := range results {
		var obj map[string]interface{}
		if err := json.Unmarshal([]byte(resultStr), &obj); err != nil {
			return nil, fmt.Errorf("failed to unmarshal result string: %v", err)
		}
		objects = append(objects, obj)
	}

	// Return the slice of objects directly.
	return objects, nil
}


func (c *AssetTransferContract) GetAllAssets(ctx contractapi.TransactionContextInterface) ([]string, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	iterator, err := ctx.GetStub().GetPrivateDataByRange("_implicit_org_"+user, "A", "B")
	if err != nil {
			return nil, fmt.Errorf("failed to get private data by range: %v", err)
	}

	results, err := GetAllResults(iterator)
	if err != nil {
			return nil, err
	}

	return results, nil
}

func (c *AssetTransferContract) GetAllHistories(ctx contractapi.TransactionContextInterface) ([]string, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	iterator, err := ctx.GetStub().GetPrivateDataByRange("_implicit_org_"+user, "H", "P")
	if err != nil {
			return nil, fmt.Errorf("failed to get private data by range: %v", err)
	}

	results, err := GetAllResults(iterator)
	if err != nil {
			return nil, err
	}

	return results, nil
}

func (c *AssetTransferContract) GetAllProposals(ctx contractapi.TransactionContextInterface) ([]string, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	iterator, err := ctx.GetStub().GetPrivateDataByRange("_implicit_org_"+user, "P", "Q")
	if err != nil {
			return nil, fmt.Errorf("failed to get private data by range: %v", err)
	}

	results, err := GetAllResults(iterator)
	if err != nil {
			return nil, err
	}

	return results, nil
}

// VerifyTransaction verifies a transaction history entry.
// func (c *AssetTransferContract) VerifyTransaction(ctx contractapi.TransactionContextInterface, id string) (bool, error) {
// 	user, err := ctx.GetClientIdentity().GetMSPID()
// 	if err != nil {
// 			return false, fmt.Errorf("failed to get client identity: %v", err)
// 	}

// 	history, err := c.GetHistory(ctx, id)
// 	if err != nil {
// 			return false, err
// 	}

// 	if tr, ok := history.Record.(TransactionRecord); ok {
// 			if tr.FromOrg != user {
// 					return false, fmt.Errorf("transaction %s can only be verified by %s", id, tr.FromOrg)
// 			}
// 			tr.Verified = true
// 			history.Record = tr
// 			historyJSON, err := json.Marshal(SortKeys(history))
// 			err = ctx.GetStub().PutPrivateData("_implicit_org_"+user, history.ID, historyJSON)
// 			if err != nil {
// 					return false, err
// 			}
// 			return true, nil
// 	}

// 	return false, fmt.Errorf("history %s is not a transaction", id)
// }


func (c *AssetTransferContract) GetAsset(ctx contractapi.TransactionContextInterface, id string) (*Asset, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	if !strings.HasPrefix(id, "A") {
			return nil, fmt.Errorf("invalid asset ID: %s", id)
	}

	assetAsBytes, err := ctx.GetStub().GetPrivateData("_implicit_org_"+user, id)
	if err != nil {
			return nil, fmt.Errorf("failed to get asset %s: %v", id, err)
	}
	if assetAsBytes == nil {
			return nil, fmt.Errorf("asset %s does not exist", id)
	}

	var asset Asset
	err = json.Unmarshal(assetAsBytes, &asset)
	if err != nil {
			return nil, fmt.Errorf("failed to unmarshal asset %s: %v", id, err)
	}

	return &asset, nil
}


func (c *AssetTransferContract) GetProposal(ctx contractapi.TransactionContextInterface, id string) (*Proposal, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	if !strings.HasPrefix(id, "P") {
			return nil, fmt.Errorf("invalid proposal ID: %s", id)
	}

	proposalAsBytes, err := ctx.GetStub().GetPrivateData("_implicit_org_"+user, id)
	if err != nil {
			return nil, fmt.Errorf("failed to get proposal %s: %v", id, err)
	}
	if proposalAsBytes == nil {
			return nil, fmt.Errorf("proposal %s does not exist", id)
	}

	var proposal Proposal
	err = json.Unmarshal(proposalAsBytes, &proposal)
	if err != nil {
			return nil, fmt.Errorf("failed to unmarshal proposal %s: %v", id, err)
	}

	return &proposal, nil
}


func (c *AssetTransferContract) GetHistory(ctx contractapi.TransactionContextInterface, id string) (*History, error) {
	user, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
			return nil, fmt.Errorf("failed to get client identity: %v", err)
	}

	if !strings.HasPrefix(id, "H") {
			return nil, fmt.Errorf("invalid history ID: %s", id)
	}

	historyAsBytes, err := ctx.GetStub().GetPrivateData("_implicit_org_"+user, id)
	if err != nil {
			return nil, fmt.Errorf("failed to get history %s: %v", id, err)
	}
	if historyAsBytes == nil {
			return nil, fmt.Errorf("history %s does not exist", id)
	}

	var history History
	err = json.Unmarshal(historyAsBytes, &history)
	if err != nil {
			return nil, fmt.Errorf("failed to unmarshal history %s: %v", id, err)
	}

	return &history, nil
}

// func (c *AssetTransferContract) RejectProposal(ctx contractapi.TransactionContextInterface, id string) error {
//     user, err := ctx.GetClientIdentity().GetMSPID()
//     if err != nil {
//         return fmt.Errorf("failed to get client identity: %v", err)
//     }

//     proposal, err := c.GetProposal(ctx, id)
//     if err != nil {
//         return err
//     }
//     if proposal.Buyer != user {
//         return fmt.Errorf("proposal %s can only be rejected by %s", id, proposal.Buyer)
//     }

//     eventPayload := fmt.Sprintf("Trade proposal: %s rejected by %s.", proposal.ID, user)
//     ctx.GetStub().SetEvent("Proposal"+proposal.ID+"Rejected", []byte(eventPayload))

//     err = ctx.GetStub().DelPrivateData("_implicit_org_"+user, id)
//     if err != nil {
//         return fmt.Errorf("failed to delete proposal: %v", err)
//     }

//     return nil
// }