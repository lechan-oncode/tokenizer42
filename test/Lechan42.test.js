const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Lechan42", function () {
  let token, owner, alice, bob;
  const ONE = 10n ** 18n; // 1 LC42 in smallest units

  // Runs before EACH test: a fresh contract, so tests don't affect each other
  beforeEach(async function () {
    [owner, alice, bob] = await ethers.getSigners();          // 3 fake accounts
    const Lechan42 = await ethers.getContractFactory("Lechan42");
    token = await Lechan42.deploy();                           // deployed by `owner`
  });

  describe("Deployment", function () {
    it("has the right name, symbol and decimals", async function () {
      expect(await token.name()).to.equal("lechan42");
      expect(await token.symbol()).to.equal("LC42");
      expect(await token.decimals()).to.equal(18);
    });

    it("gives the initial supply to the deployer and makes them owner", async function () {
      expect(await token.totalSupply()).to.equal(1_000_000n * ONE);
      expect(await token.balanceOf(owner.address)).to.equal(1_000_000n * ONE);
      expect(await token.getOwner()).to.equal(owner.address);
    });
  });

  describe("transfer", function () {
    it("moves tokens and emits Transfer", async function () {
      await expect(token.transfer(alice.address, 50n * ONE))
        .to.emit(token, "Transfer")
        .withArgs(owner.address, alice.address, 50n * ONE);
      expect(await token.balanceOf(alice.address)).to.equal(50n * ONE);
    });

    it("reverts when the balance is too low", async function () {
      await expect(token.connect(alice).transfer(bob.address, 1n))
        .to.be.revertedWith("lechan42: balance too low");
    });
  });

  describe("approve / transferFrom", function () {
    it("lets a spender move tokens within the allowance", async function () {
      await token.approve(alice.address, 30n * ONE);                                     // owner allows Alice 30
      await token.connect(alice).transferFrom(owner.address, bob.address, 20n * ONE);    // Alice moves 20 to Bob
      expect(await token.balanceOf(bob.address)).to.equal(20n * ONE);
      expect(await token.allowance(owner.address, alice.address)).to.equal(10n * ONE);   // 30 - 20 left
    });

    it("blocks spending above the allowance", async function () {
      await token.approve(alice.address, 30n * ONE);
      await expect(token.connect(alice).transferFrom(owner.address, bob.address, 50n * ONE))
        .to.be.revertedWith("lechan42: allowance too low");
    });
  });

  describe("Owner privileges", function () {
    it("only the owner can mint", async function () {
      // 1. Alice tries to mint → expect revertedWith your onlyOwner message
      // 2. owner mints 100 LC42 to Alice → expect Alice's balance to be 100
    });

    it("cannot mint above MAX_SUPPLY", async function () {
      // owner tries to mint 42,000,000 LC42 (1M already exists!) → expect revert
    });

    it("transferOwnership moves admin rights", async function () {
      // 1. owner calls transferOwnership(alice.address)
      // 2. expect getOwner() to equal alice.address
      // 3. the OLD owner tries to mint → expect revert
    });
  });

  describe("burn", function () {
    it("destroys the caller's tokens and lowers totalSupply", async function () {
      // owner burns 1,000 LC42 → expect totalSupply to be 999,000 LC42
    });
  });  
});