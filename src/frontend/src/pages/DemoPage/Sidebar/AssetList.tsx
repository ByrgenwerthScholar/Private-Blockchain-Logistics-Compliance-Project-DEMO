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
import { Asset } from '../../../types/types';

interface AssetListBoxProps {
  assets: Asset[];
  loading?: boolean;
  onPropose: (asset: Asset) => void;
  onTransfer: (asset: Asset) => void;
  onAddAsset: () => void;
}

const AssetListBox: React.FC<AssetListBoxProps> = ({
  assets,
  onPropose,
  onTransfer,
  onAddAsset,
}) => {
  // State to track which asset is selected (expanded)
  const [selectedAssetId, setSelectedAssetId] = useState<string | null>(null);

  const handleSelectAsset = (assetId: string) => {
    // Toggle selection: if already selected, collapse; otherwise expand
    setSelectedAssetId((prev) => (prev === assetId ? null : assetId));
  };

  return (
    <Card
      sx={{
        mt: 2,
        maxHeight: 400, // Limit the height so it becomes scrollable when assets overflow
        overflowY: 'auto',
        borderRadius: 2,
        boxShadow: 3,
      }}
    >
      <CardContent sx={{ p: 1 }}>
        {assets.map((asset) => {
          const isSelected = asset.id === selectedAssetId;
          return (
            <Box
              key={asset.id}
              sx={{
                mb: 1,
                borderRadius: 1,
                border: '1px solid #ddd',
                overflow: 'hidden',
                transition: 'all 0.3s ease',
              }}
            >
              {/* Asset Row (always visible) */}
              <Box
                onClick={() => handleSelectAsset(asset.id)}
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
                  {asset.id}
                </Typography>
                {/* Simple indicator for expanded/collapsed state */}
                <Typography variant="body2" color="text.secondary">
                  {isSelected ? '▲' : '▼'}
                </Typography>
              </Box>

              {/* Expanded area for selected asset */}
              <Collapse in={isSelected} timeout="auto" unmountOnExit>
                <Divider />
                <Box sx={{ p: 1 }}>
                  <Typography variant="body2" color="text.secondary" sx={{ mb: 1 }}>
                    {asset.model || 'No additional details.'}
                  </Typography>
                  <Box sx={{ display: 'flex', justifyContent: 'flex-end', gap: 1 }}>
                    <Button
                      size="small"
                      variant="contained"
                      color="primary"
                      onClick={() => onPropose(asset)}
                    >
                      Propose
                    </Button>
                    <Button
                      size="small"
                      variant="outlined"
                      color="primary"
                      onClick={() => onTransfer(asset)}
                    >
                      Transfer
                    </Button>
                  </Box>
                </Box>
              </Collapse>
            </Box>
          );
        })}
        {/* Bottom Plus Button */}
        <Box sx={{ display: 'flex', justifyContent: 'center', mt: 1 }}>
          <IconButton
            color="primary"
            onClick={onAddAsset}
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

export default AssetListBox;
