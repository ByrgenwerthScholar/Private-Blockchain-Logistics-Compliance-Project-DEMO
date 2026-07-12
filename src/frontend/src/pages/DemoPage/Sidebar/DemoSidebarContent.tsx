import React from 'react';
import { Typography } from '@mui/material';
import DemoSelector from './DemoSelector';
import ControlButtons from './ControlButtons';
import ManualInputForm from './ManualInputForm';
import { useSelector } from 'react-redux';
import { RootState } from '../../../store/store';

const DemoSidebarContent: React.FC = () => {
  const selectedDemo = useSelector((state: RootState) => state.demo.selectedDemo);

  return (
    <>

      <Typography variant="h6" sx={{ mb: 2 }}>
        Controls
      </Typography>

      <DemoSelector />

      <ControlButtons />

      {selectedDemo === 'manual' && <ManualInputForm />}
    </>
  );
};

export default DemoSidebarContent;
