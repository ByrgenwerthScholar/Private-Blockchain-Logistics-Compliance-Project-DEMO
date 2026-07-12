import axios from 'axios';
import { Asset, Proposal } from '../types/types';

const createApiClient = (org: string) => {
  return axios.create({
    baseURL: `http://localhost:3000`, 
    headers: {
      'Content-Type': 'application/json',
    },
  });
};

const addNewAsset = async (
  org: string,
  assetData: { name: string; size: string }
) => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.post(`/${org}/addnew`, assetData); 
    return response.data;
  } catch (error: any) {
    throw new Error(error.response?.data?.message || 'Failed to add asset');
  }
};

const transferInit = async (
  asset: Asset, 
  buyer: string,
  org: string
) => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.post(`/${org}/transferinit`, {asset: asset, msp: buyer}); 
    return response.data;
  } catch (error: any) {
    throw new Error(error.response?.data?.message || 'Failed to transfer asset');
  }
};

const acceptProposal = async (org: string, proposalId: string) => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.post(`/${org}/acceptproposal`, { proposalId }); 
    return response.data;
  } catch (error: any) {
    throw new Error(error.response?.data?.message || 'Failed to accept proposal');
  }
};

const transferAsset = async (
  org: string, 
  asset: Asset,
  proposal: Proposal
  ) => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.post(`/${org}/transfer`, {asset: asset, proposal: proposal}); 
    return response.data;
  } catch (error: any) {
    throw new Error(error.response?.data?.message || 'Failed to transfer asset');
  }
};

const getProposals = async (org: string) => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.get(`/${org}/getallproposals`); 
    const data = response.data;

    if (Array.isArray(data)) {
      const proposals: Proposal[] = data.map((item: string) => {
          try {
              return JSON.parse(item) as Proposal;
          } catch (e) {
              console.error('Failed to parse proposal item:', e);
              return null; 
          }
      }).filter((item): item is Proposal => item !== null); 

      return proposals;
    } else {
      throw new Error('Invalid data format received from the server.');
    }
  } catch (error: any) {
    throw new Error(error.response?.data?.message || 'Failed to fetch proposals');
  }
}

const getAll = async (org: string): Promise<{
  assets: Asset[];
  proposals: Proposal[];
  histories: History[];
}> => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.get(`/${org}/getall`);
    const data = response.data;

    if (Array.isArray(data)) {
      const assets: Asset[] = [];
      const proposals: Proposal[] = [];
      const histories: History[] = [];

      data.forEach((item: any) => {
        if (typeof item.id !== 'string') {
          console.error('Item does not have a valid id:', item);
          return;
        }

        const prefix = item.id.charAt(0).toUpperCase();
        switch (prefix) {
          case 'A':
            assets.push(item as Asset);
            break;
          case 'P':
            proposals.push(item as Proposal);
            break;
          case 'H':
            histories.push(item as History);
            break;
          default:
            console.warn('Unknown item type:', item);
        }
      });

      return { assets, proposals, histories };
    } else {
      throw new Error('Invalid data format received from the server.');
    }
  } catch (error: any) {
    console.error('Error fetching all data:', error);
    throw new Error(error.response?.data?.message || 'Failed to fetch data');
  }
};



const getAssets = async (org: string) => {
  try {
    const apiClient = createApiClient(org);
    const response = await apiClient.post(`/${org}/getallassets?_=${Date.now()}`, {
      headers: { 'Cache-Control': 'no-cache' }
    });
    const data = response.data;
    console.log('sending req to: ', `/${org}/getallassets?_=${Date.now()}`);
    if (Array.isArray(data)) {
      const assets: Asset[] = data.map((item: string) => {
          try {
              return JSON.parse(item) as Asset;
          } catch (e) {
              console.error('Failed to parse asset item:', e);
              return null; 
          }
      }).filter((item): item is Asset => item !== null); 

      return assets;
    } else {
      throw new Error('Invalid data format received from the server.');
    }
  } catch (error: any) {
    throw new Error(error.response?.data?.message || 'Failed to fetch assets');
  }
}

const fabricService = {
  addNewAsset,
  transferInit,
  acceptProposal,
  transferAsset,
  getProposals,
  getAssets,
  getAll,
};

export default fabricService;
