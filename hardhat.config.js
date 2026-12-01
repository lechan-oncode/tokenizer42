require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();               // loads .env into process.env

module.exports = {
  solidity: "0.8.24",
  paths: { sources: "./code" },
  networks: {
    bscTestnet: {
      url: "https://data-seed-prebsc-1-s1.bnbchain.org:8545",   // public BSC testnet node (RPC)
      chainId: 97,                                              // BSC testnet ID
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
    },
  },
};
