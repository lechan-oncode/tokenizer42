const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deploying with account:", deployer.address);

  const token = await ethers.deployContract("Lechan42");  // runs the constructor
  await token.waitForDeployment();                         // waits until it's mined in a block

  console.log("Lechan42 deployed to:", await token.getAddress());
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});