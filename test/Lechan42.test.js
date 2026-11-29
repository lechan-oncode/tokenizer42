const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("lechan42 (LC42)", function () {
  let token, owner, alice, bob;
  const SUPPLY = ethers.parseUnits("1000000", 18);

  beforeEach(async function () {
    [owner, alice, bob] = await ethers.getSigners();
    token = await ethers.deployContract("lechan42");
  });

  describe("token info", function () {
    it("has the right name, symbol and decimals", async function () {
      expect(await token.name()).to.equal("lechan42");
      expect(await token.symbol()).to.equal("LC42");
      expect(await token.decimals()).to.equal(18);
    });

    it("mints the whole supply to the deployer", async function () {
      expect(await token.totalSupply()).to.equal(SUPPLY);
      expect(await token.balanceOf(owner.address)).to.equal(SUPPLY);
      expect(await token.owner()).to.equal(owner.address);
    });
  });

  describe("transfer", function () {
    it("moves tokens and emits Transfer", async function () {
      await expect(token.transfer(alice.address, 100n))
        .to.emit(token, "Transfer")
        .withArgs(owner.address, alice.address, 100n);
      expect(await token.balanceOf(alice.address)).to.equal(100n);
      expect(await token.balanceOf(owner.address)).to.equal(SUPPLY - 100n);
    });

    it("reverts on insufficient balance", async function () {
      await expect(token.connect(alice).transfer(bob.address, 1n))
        .to.be.revertedWith("LC42: insufficient balance");
    });

    it("reverts on transfer to the zero address", async function () {
      await expect(token.transfer(ethers.ZeroAddress, 1n))
        .to.be.revertedWith("LC42: transfer to zero address");
    });
  });

  describe("approve / transferFrom", function () {
    it("sets allowance and emits Approval", async function () {
      await expect(token.approve(alice.address, 500n))
        .to.emit(token, "Approval")
        .withArgs(owner.address, alice.address, 500n);
      expect(await token.allowance(owner.address, alice.address)).to.equal(500n);
    });

    it("lets a spender move tokens and decreases the allowance", async function () {
      await token.approve(alice.address, 500n);
      await expect(token.connect(alice).transferFrom(owner.address, bob.address, 200n))
        .to.emit(token, "Transfer")
        .withArgs(owner.address, bob.address, 200n);
      expect(await token.balanceOf(bob.address)).to.equal(200n);
      expect(await token.allowance(owner.address, alice.address)).to.equal(300n);
    });

    it("does not decrease an infinite allowance", async function () {
      await token.approve(alice.address, ethers.MaxUint256);
      await token.connect(alice).transferFrom(owner.address, bob.address, 200n);
      expect(await token.allowance(owner.address, alice.address)).to.equal(ethers.MaxUint256);
    });

    it("reverts when the allowance is too low", async function () {
      await token.approve(alice.address, 100n);
      await expect(token.connect(alice).transferFrom(owner.address, bob.address, 101n))
        .to.be.revertedWith("LC42: insufficient allowance");
    });
  });
});
