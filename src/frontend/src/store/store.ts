import { configureStore } from '@reduxjs/toolkit';
import demoReducer from './slices/demoSlice';
import docsReducer from './slices/docsSlice';
import orgsReducer from './slices/orgsSlice';

const store = configureStore({
  reducer: {
    demo: demoReducer,
    docs: docsReducer,
    orgs: orgsReducer,
  },
});

export type RootState = ReturnType<typeof store.getState>;
export type AppDispatch = typeof store.dispatch;

export default store;
