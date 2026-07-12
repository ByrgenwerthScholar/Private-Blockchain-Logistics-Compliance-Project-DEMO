export interface Proposal {
  id: string;
  date: string;
  assetId: string;
  seller: string;
  buyer: string;
  model: string;
  size: string;
  accepted: boolean;
  assetHash: string;
}

export interface Asset {
  id: string;
  model: string;
  size: string;
  accumulator: string;
}

export interface Org {
  MSP: string;
  assets: Asset[];
  proposals: Proposal[];
  history: History[];
}


export interface History {
  id: string;
  type: string;
  record: any; 
}


export interface AddRecord {
  assetId: string;
  org: string;
  date: string;
}


export interface TransactionRecord {
  fromOrg: string;
  toOrg: string;
  model: string;
  size: string;
  date: string;
  verified: boolean;
}


export interface DeleteRecord {
  id: string;
  org: string;
  date: string;
}
