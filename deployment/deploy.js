const { ethers } = require("hardhat");

async function main() {
  const signers = [process.env.SIGNER_1, process.env.SIGNER_2, process.env.SIGNER_3];
  const [deployer] = await ethers.getSigners();
  console.log("Deployer:", deployer.address);
  console.log("Signers: ", signers);

  const token = await ethers.deployContract("Lechan42", [signers]);
  await token.waitForDeployment();

  console.log("Lechan42 deployed to:", await token.getAddress());
}

main().catch((e) => { console.error(e); process.exitCode = 1; });