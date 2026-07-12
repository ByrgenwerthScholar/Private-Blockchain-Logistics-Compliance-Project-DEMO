import express from 'express';
import { connect } from '@hyperledger/fabric-gateway';
const router = express.Router();
import { channelName, chaincodeName, utf8Decoder, newGrpcConnection3, newIdentity3, newSigner3, displayInputParameters3} from './utils/vars';

router.get('/getallhistories', async (req, res) => {
  await displayInputParameters3();

  const client = await newGrpcConnection3();

  const gateway = connect({
      client,
      identity: await newIdentity3(),
      signer: await newSigner3(),
      // Default timeouts for different gRPC calls
      evaluateOptions: () => {
          return { deadline: Date.now() + 5000 }; // 5 seconds
      },
      endorseOptions: () => {
          return { deadline: Date.now() + 15000 }; // 15 seconds
      },
      submitOptions: () => {
          return { deadline: Date.now() + 5000 }; // 5 seconds
      },
      commitStatusOptions: () => {
          return { deadline: Date.now() + 60000 }; // 1 minute
      },
  });

  try {
    const network = gateway.getNetwork(channelName);

    
    const contract = network.getContract(chaincodeName);


    const assets = await contract.submitTransaction('GetAllHistories');
    const resultJson = utf8Decoder.decode(assets);
    const result = JSON.parse(resultJson);
    
    res.send(result);

  } catch(error) {
  console.error('******** FAILED to run the application:', error);
  } finally {
    gateway.close();
    client.close();
  };
});

router.post('/audit', async (req, res) => {

  await displayInputParameters3();

  const client = await newGrpcConnection3();

  const gateway = connect({
      client,
      identity: await newIdentity3(),
      signer: await newSigner3(),
      // Default timeouts for different gRPC calls 
      evaluateOptions: () => {
          return { deadline: Date.now() + 5000 }; // 5 seconds
      },
      endorseOptions: () => {
          return { deadline: Date.now() + 15000 }; // 15 seconds
      },
      submitOptions: () => {
          return { deadline: Date.now() + 5000 }; // 5 seconds
      },
      commitStatusOptions: () => {
          return { deadline: Date.now() + 60000 }; // 1 minute
      },
  });

  try {
      
    const network = gateway.getNetwork(channelName);

    const contract = network.getContract(chaincodeName);

      
      console.log('Asset added successfully');
      res.send("Asset added successfully");

    } catch(error) {
    console.error('******** FAILED to run the application:', error);
    } finally {
      gateway.close();
      client.close();
    };

    router.post('/delete', async (req, res) => {
      console.log("body:" + JSON.stringify(req.body)) // Log to debug
      const assets = req.body.assets as string[];
    
      await displayInputParameters3();
    

      const client = await newGrpcConnection3();
    
      const gateway = connect({
          client,
          identity: await newIdentity3(),
          signer: await newSigner3(),
          // Default timeouts for different gRPC calls 
          evaluateOptions: () => {
              return { deadline: Date.now() + 5000 }; // 5 seconds
          },
          endorseOptions: () => {
              return { deadline: Date.now() + 15000 }; // 15 seconds
          },
          submitOptions: () => {
              return { deadline: Date.now() + 5000 }; // 5 seconds
          },
          commitStatusOptions: () => {
              return { deadline: Date.now() + 60000 }; // 1 minute
          },
      });
    
      try {
          
          const network = gateway.getNetwork(channelName);
    

          const contract = network.getContract(chaincodeName);

          for (const asset of assets) {
          await contract.submitTransaction('DeleteAsset', asset);
          }
          
          res.send("Asset deleted successfully");
    
        } catch(error) {
        console.error('******** FAILED to run the application:', error);
        } finally {
          gateway.close();
          client.close();
        };
    });
});

module.exports = router;