import React, { useState } from 'react';
import Box from '@mui/material/Box';
import Card from '@mui/material/Card';
import CardContent from '@mui/material/CardContent';
import Typography from '@mui/material/Typography';
import Button from '@mui/material/Button';
import IconButton from '@mui/material/IconButton';
import AddIcon from '@mui/icons-material/Add';
import Collapse from '@mui/material/Collapse';
import Divider from '@mui/material/Divider';
import { Proposal } from '../../../types/types';

interface ProposalListBoxProps {
  proposals: Proposal[];
  loading?: boolean;
  currentOrg: string;
  onApprove: (proposal: Proposal) => void;
  onReject: (proposal: Proposal) => void;
  onAddProposal: () => void;
}

const ProposalListBox: React.FC<ProposalListBoxProps> = ({
  proposals,
  loading,
  currentOrg,
  onApprove,
  onReject,
  onAddProposal,
}) => {
  // State to track which proposal is selected (expanded)
  const [selectedProposalId, setSelectedProposalId] = useState<string | null>(null);

  const handleSelectProposal = (proposalId: string) => {
    // Toggle selection: if already selected, collapse; otherwise expand
    setSelectedProposalId((prev) => (prev === proposalId ? null : proposalId));
  };

  return (
    <Card
      sx={{
        mt: 2,
        maxHeight: 400, 
        overflowY: 'auto',
        borderRadius: 2,
        boxShadow: 3,
      }}
    >
      <CardContent sx={{ p: 1 }}>
        {proposals.map((proposal) => {
          const isSelected = proposal.id === selectedProposalId;
          return (
            <Box
              key={proposal.id}
              sx={{
                mb: 1,
                borderRadius: 1,
                border: '1px solid #ddd',
                overflow: 'hidden',
                transition: 'all 0.3s ease',
              }}
            >
             
              <Box
                onClick={() => handleSelectProposal(proposal.id)}
                sx={{
                  cursor: 'pointer',
                  p: 1,
                  backgroundColor: isSelected ? 'primary.light' : 'background.paper',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                }}
              >
                <Typography variant="body1" noWrap>
                  {proposal.id}
                </Typography>
                <Typography variant="body2" color="text.secondary">
                  {isSelected ? '▲' : '▼'}
                </Typography>
              </Box>

              <Collapse in={isSelected} timeout="auto" unmountOnExit>
                <Divider />
                <Box sx={{ p: 1 }}>
                <Typography variant="body2" color="text.secondary" sx={{ mb: 1 }}>
                  Asset: {proposal.assetId || 'N/A'},{' '}
                  {currentOrg === proposal.seller 
                    ? `To Org: ${proposal.buyer || 'N/A'}` 
                    : `From Org: ${proposal.seller || 'N/A'}`}
                </Typography>
                  <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 1 }}>
                    <Button
                      size="small"
                      variant="contained"
                      color="primary"
                      onClick={() => onApprove(proposal)}
                    >
                      Approve
                    </Button>
                    <Button
                      size="small"
                      variant="outlined"
                      color="primary"
                      onClick={() => onReject(proposal)}
                    >
                      Reject
                    </Button>
                  </Box>
                </Box>
              </Collapse>
            </Box>
          );
        })}
        <Box sx={{ display: 'flex', justifyContent: 'center', mt: 1 }}>
          <IconButton
            color="primary"
            onClick={onAddProposal}
            sx={{
              border: '1px dashed',
              borderRadius: 1,
              p: 1,
            }}
          >
            <AddIcon />
          </IconButton>
        </Box>
      </CardContent>
    </Card>
  );
};

export default ProposalListBox;
