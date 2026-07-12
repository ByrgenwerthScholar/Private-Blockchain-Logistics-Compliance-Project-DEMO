import React, { useState, useEffect } from 'react';
import { Box, FormControl, InputLabel, Select, MenuItem } from '@mui/material';
import {
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  Button,
} from '@mui/material';
import { useDispatch } from 'react-redux';
import { v4 as uuidv4 } from 'uuid';
import { useSelector } from 'react-redux';
import { RootState } from '../../../store/store';
import { SelectChangeEvent } from '@mui/material/Select';
import AssetListBox from './AssetList';
import { Asset, Proposal } from '../../../types/types';
import fabricService  from '../../../services/fabricService';
import { addOrg } from '../../../store/slices/demoSlice';
import ProposalListBox from './ProposalList';

const ManualInputForm: React.FC = () => {
  const dispatch = useDispatch();
  const [formData, setFormData] = useState({
    price: '',
    amount: '',
    country: '',
  });

  const [selectedOrg, setSelectedOrg] = useState<string | null>(null);
  const [assets, setAssets] = useState<Asset[]>([]);
  const [proposals, setProposals] = useState<Proposal[]>([]);
  const [loading, setLoading] = useState<boolean>(false);
  const [error, setError] = useState<string | null>(null);
  const [openAddOrg, setOpenAddOrg] = useState<boolean>(false);
  const [newOrgMSP, setNewOrgMSP] = useState<string>('');
  const [openAddAsset, setOpenAddAsset] = useState<boolean>(false);
  const [openAddProposal, setOpenAddProposal] = useState<boolean>(false);
  const [proposedAsset, setProposedAsset] = useState<Asset | null>(null);
  const [proposalOrg, setProposalOrg] = useState<string>('');
  const [newAssetModel, setNewAssetModel] = useState<string>('');
  const [newAssetSize, setNewAssetSize] = useState<string>('');

  const orgs = useSelector((state: RootState) => state.demo.context.orgs || []);
  const handleChange = (event: SelectChangeEvent<string>) => {
    const value = event.target.value;
    if (value === 'add') {
      setOpenAddOrg(true);
      return;
    }
    setSelectedOrg(value);
  };
  useEffect(() => {
    console.log('trying to fetch assets');
    if (!selectedOrg) {
      console.log('No org selected');
      return;
    }
    console.log('fetching assets');
    const fetchAssets = async () => {
      setLoading(true);
      try {
        const fetched = await fabricService.getAll(selectedOrg);
        const fetchedAssets = fetched.assets;
        const fetchedProposals = fetched.proposals;
        setAssets(fetchedAssets);
        setProposals(fetchedProposals);
      } catch (err) {
        setError('Failed to load assets');
      } finally {
        setLoading(false);
      }
    };

    if (selectedOrg) {
      fetchAssets();
    }
  }, [selectedOrg]);

  const refreshData = async () => {
    if (!selectedOrg) return;
    setLoading(true);
    try {
      const fetched = await fabricService.getAll(selectedOrg);
      const fetchedAssets = fetched.assets;
      const fetchedProposals = fetched.proposals;
      setAssets(fetchedAssets);
      setProposals(fetchedProposals);
    } catch (err) {
      setError('Failed to load assets');
    } finally {
      setLoading(false);
    }
  };
  
  const handlePropose = (asset: Asset) => {
    setProposedAsset(asset); 
    setOpenAddProposal(true);
  };

  const handleApproveProposal = (proposal: Proposal) => {
    if (!selectedOrg) return; 
    fabricService.acceptProposal(selectedOrg, proposal.id)
      .then(() => {
        console.log("Proposal approved:", proposal.id);
        // Optionally, refresh your proposals state here.
      })
      .catch((err) => {
        console.error("Error approving proposal:", err);
      });
  };

  const handleTransferAsset = (asset: Asset) => {
    // Find a proposal for this asset.
    const proposal = proposals.find((p) => p.assetId === asset.id);
    if (!selectedOrg) {
      console.error("No org selected");
      return;
    }
    if (!proposal) {
      console.error("No proposal found for asset", asset.id);
      return;
    }
    // Call your fabric service function with the required parameters.
    fabricService.transferAsset(selectedOrg, asset, proposal)
      .then(() => {
        console.log("Asset transferred successfully");
        setTimeout(() => {
          refreshData();
        }, 500);
      })
      .catch((error) => {
        console.error("Error transferring asset:", error);
      });
  };

const handleAddAssetClick = () => {
  setOpenAddAsset(true);
};

  return (
    <Box sx={{ mt: 2 }}>
      <FormControl fullWidth variant="outlined" sx={{ mb: 2 }}>
      <InputLabel id="demo-select-label">Select Org</InputLabel>
      <Select
        labelId="demo-select-label"
        id="demo-select"
        value={selectedOrg ?? ''}
        label="Select Org"
        onChange={handleChange}
      >
        <MenuItem value="add" sx={{ color: '#e3e3e3aa', backgroundColor: '#545454.200' }}>
         <em>Add Org</em>
        </MenuItem>
        {orgs.map((org) => (
          <MenuItem key={org.MSP} value={org.MSP}>
            {org.MSP}
          </MenuItem>
        ))}
      </Select>
    </FormControl>
    {selectedOrg ? <><AssetListBox
      assets={assets}
      loading={loading}
      onPropose={handlePropose}
      onTransfer={handleTransferAsset}
      onAddAsset={handleAddAssetClick}
    /> 
    <ProposalListBox
      proposals={proposals}
      loading={loading}
      currentOrg={selectedOrg}
      onApprove={handleApproveProposal}
      onReject={(proposal) => console.log('Reject proposal:', proposal)}
      onAddProposal={() => console.log('Add proposal clicked')}
    /> </>
    : null} 
    <Dialog open={openAddOrg} onClose={() => setOpenAddOrg(false)}>
      <DialogTitle>Add Organization</DialogTitle>
        <DialogContent>
          <TextField
            autoFocus
            margin="dense"
            label="Org MSP"
            fullWidth
            value={newOrgMSP}
            onChange={(e) => setNewOrgMSP(e.target.value)}
          />
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setOpenAddOrg(false)}>Cancel</Button>
          <Button
            onClick={() => {
              dispatch(addOrg({ MSP: newOrgMSP, assets: [], proposals: [], history: [] }));
              setSelectedOrg(newOrgMSP);
              setOpenAddOrg(false);
              setNewOrgMSP('');
            }}
            disabled={!newOrgMSP.trim()}
          >
            Add Org
          </Button>
        </DialogActions>
      </Dialog>
      <Dialog open={openAddProposal} onClose={() => setOpenAddProposal(false)}>
  <DialogTitle>
    Send Proposal for Asset: {proposedAsset ? proposedAsset.id : ''}
  </DialogTitle>
  <DialogContent>
    <TextField
      autoFocus
      margin="dense"
      label="Org for Proposal"
      fullWidth
      value={proposalOrg}
      onChange={(e) => setProposalOrg(e.target.value)}
    />
  </DialogContent>
  <DialogActions>
    <Button
      onClick={() => {
        setOpenAddProposal(false);
        setProposalOrg('');
        setProposedAsset(null);
      }}
    >
      Cancel
    </Button>
    <Button
      onClick={() => {
        console.log("Proposal submitted for asset:", proposedAsset, "to org:", proposalOrg);
        fabricService.transferInit(proposedAsset!, proposalOrg, selectedOrg!);
        setOpenAddProposal(false);
        setProposalOrg('');
        setProposedAsset(null);
      }}
      disabled={!proposalOrg.trim()}
    >
      Send Proposal
    </Button>
  </DialogActions>
</Dialog>



    </Box>
  );
};

export default ManualInputForm;
