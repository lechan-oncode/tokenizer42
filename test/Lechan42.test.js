const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

describe("Lechan42", function () {
  let token, jon, ali, mei, holder, g1, g2, bob, thief;
  const ONE = 10n ** 18n;

  // Helper: 2 signers approve an action id
  async function approveBy2(id) {
    await token.connect(jon).approveAction(id);
    await token.connect(ali).approveAction(id);
  }

  beforeEach(async function () {
    [jon, ali, mei, holder, g1, g2, bob, thief] = await ethers.getSigners();
    token = await ethers.deployContract("Lechan42", [[jon.address, ali.address, mei.address]]);
  });

  /* -------------------------------------------------------------- */
  describe("Deployment", function () {
    it("sets name, symbol, decimals, supply and owner", async function () {
      expect(await token.name()).to.equal("Lechan42");
      expect(await token.symbol()).to.equal("LC42");
      expect(await token.decimals()).to.equal(18);
      expect(await token.totalSupply()).to.equal(1_000_000n * ONE);
      expect(await token.balanceOf(jon.address)).to.equal(1_000_000n * ONE);
      expect(await token.getOwner()).to.equal(jon.address);
    });

    it("stores the 3 signers", async function () {
      expect(await token.getSigners()).to.deep.equal([jon.address, ali.address, mei.address]);
      expect(await token.isSigner(mei.address)).to.equal(true);
      expect(await token.isSigner(bob.address)).to.equal(false);
    });

    it("rejects bad signer lists", async function () {
      const F = await ethers.getContractFactory("Lechan42");
      await expect(F.deploy([jon.address, ali.address]))
        .to.be.revertedWithCustomError(F, "AdminMultisigWrongSignerCount").withArgs(2, 3);
      await expect(F.deploy([jon.address, ali.address, jon.address]))
        .to.be.revertedWithCustomError(F, "AdminMultisigDuplicateSigner").withArgs(jon.address);
      await expect(F.deploy([jon.address, ali.address, ethers.ZeroAddress]))
        .to.be.revertedWithCustomError(F, "AdminMultisigZeroAddressSigner");
    });
  });

  /* -------------------------------------------------------------- */
  describe("BEP-20", function () {
    it("transfer moves tokens and emits Transfer", async function () {
      await expect(token.transfer(bob.address, 100n))
        .to.emit(token, "Transfer").withArgs(jon.address, bob.address, 100n);
      expect(await token.balanceOf(bob.address)).to.equal(100n);
    });

    it("transfer fails with too little balance or to zero address", async function () {
      await expect(token.connect(bob).transfer(jon.address, 1n))
        .to.be.revertedWithCustomError(token, "BEP20InsufficientBalance").withArgs(bob.address, 0, 1);
      await expect(token.transfer(ethers.ZeroAddress, 1n))
        .to.be.revertedWithCustomError(token, "BEP20InvalidReceiver");
    });

    it("approve + transferFrom uses the allowance", async function () {
      await expect(token.approve(bob.address, 50n))
        .to.emit(token, "Approval").withArgs(jon.address, bob.address, 50n);
      await token.connect(bob).transferFrom(jon.address, mei.address, 30n);
      expect(await token.balanceOf(mei.address)).to.equal(30n);
      expect(await token.allowance(jon.address, bob.address)).to.equal(20n);
      await expect(token.connect(bob).transferFrom(jon.address, mei.address, 21n))
        .to.be.revertedWithCustomError(token, "BEP20InsufficientAllowance").withArgs(bob.address, 20, 21);
    });

    it("infinite allowance is not reduced", async function () {
      await token.approve(bob.address, ethers.MaxUint256);
      await token.connect(bob).transferFrom(jon.address, mei.address, 10n);
      expect(await token.allowance(jon.address, bob.address)).to.equal(ethers.MaxUint256);
    });

    it("burn and burnFrom reduce supply", async function () {
      await token.burn(100n);
      expect(await token.totalSupply()).to.equal(1_000_000n * ONE - 100n);
      await token.approve(bob.address, 50n);
      await token.connect(bob).burnFrom(jon.address, 50n);
      expect(await token.totalSupply()).to.equal(1_000_000n * ONE - 150n);
    });
  });

  /* -------------------------------------------------------------- */
  describe("AdminMultisig: mint", function () {
    it("mints only after 2 approvals, and only once", async function () {
      const id = await token.mintActionId(bob.address, 500n, 1);
      await token.connect(jon).approveAction(id);
      await expect(token.mint(bob.address, 500n, 1))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotEnoughApprovals").withArgs(id, 1, 2);
      await token.connect(ali).approveAction(id);
      await token.mint(bob.address, 500n, 1);
      expect(await token.balanceOf(bob.address)).to.equal(500n);
      await expect(token.mint(bob.address, 500n, 1))
        .to.be.revertedWithCustomError(token, "AdminMultisigAlreadyExecuted");
    });

    it("votes only count for the exact details", async function () {
      const id = await token.mintActionId(bob.address, 500n, 1);
      await approveBy2(id);
      await expect(token.mint(thief.address, 500n, 1))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotEnoughApprovals");
    });

    it("outsiders cannot vote or mint; double vote blocked; revoke works", async function () {
      const id = await token.mintActionId(bob.address, 1n, 1);
      await expect(token.connect(thief).approveAction(id))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotSigner").withArgs(thief.address);
      await expect(token.connect(thief).mint(bob.address, 1n, 1))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotSigner");
      await token.connect(jon).approveAction(id);
      await expect(token.connect(jon).approveAction(id))
        .to.be.revertedWithCustomError(token, "AdminMultisigAlreadyApproved");
      await token.connect(jon).revokeAction(id);
      expect(await token.approvals(id)).to.equal(0n);
      await expect(token.connect(jon).revokeAction(id))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotApproved");
    });

    it("cannot go above the 42M cap", async function () {
      const tooMuch = 41_000_000n * ONE + 1n;
      const id = await token.mintActionId(bob.address, tooMuch, 1);
      await approveBy2(id);
      await expect(token.mint(bob.address, tooMuch, 1))
        .to.be.revertedWithCustomError(token, "BEP20CapExceeded");
    });
  });

  /* -------------------------------------------------------------- */
  describe("AdminMultisig: ownership", function () {
    it("owner alone cannot transfer or renounce ownership", async function () {
      await expect(token["transferOwnership(address)"](bob.address))
        .to.be.revertedWithCustomError(token, "Lechan42UseMultisig");
      await expect(token.renounceOwnership())
        .to.be.revertedWithCustomError(token, "Lechan42UseMultisig");
    });

    it("transfers ownership with 2 approvals", async function () {
      const id = await token.transferOwnershipActionId(bob.address, 1);
      await approveBy2(id);
      await expect(token["transferOwnership(address,uint256)"](bob.address, 1))
        .to.emit(token, "OwnershipTransferred").withArgs(jon.address, bob.address);
      expect(await token.getOwner()).to.equal(bob.address);
    });
  });

  /* -------------------------------------------------------------- */
  describe("AdminMultisig: replaceSigner", function () {
    it("swaps a signer and kills old votes", async function () {
      const oldMint = await token.mintActionId(mei.address, 1000n, 1);
      await token.connect(mei).approveAction(oldMint);

      const rid = await token.replaceSignerActionId(mei.address, bob.address, 1);
      await approveBy2(rid);
      await token.replaceSigner(mei.address, bob.address, 1);

      expect(await token.getSigners()).to.deep.equal([jon.address, ali.address, bob.address]);
      expect(await token.signerEpoch()).to.equal(1n);
      await expect(token.connect(mei).approveAction(oldMint))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotSigner");
      // mei's old vote + jon's = 2 on the OLD id, but the id changed with the epoch
      await token.connect(jon).approveAction(oldMint);
      await expect(token.mint(mei.address, 1000n, 1))
        .to.be.revertedWithCustomError(token, "AdminMultisigNotEnoughApprovals");
    });

    it("replacing a signer at any position works", async function () {
      const rid = await token.replaceSignerActionId(ali.address, bob.address, 1);
      await token.connect(jon).approveAction(rid);
      await token.connect(mei).approveAction(rid);
      await token.connect(jon).replaceSigner(ali.address, bob.address, 1);
      expect(await token.signers(1)).to.equal(bob.address);
    });
  });

  /* -------------------------------------------------------------- */
  describe("UserMultisig: guardians", function () {
    const LIMIT = 100n;

    beforeEach(async function () {
      await token.transfer(holder.address, 1000n);
      await token.connect(holder).setGuardian([g1.address, g2.address], 2, LIMIT);
    });

    it("saves the setup and cannot be set twice", async function () {
      const [gs, req, limit, epoch] = await token.getGuardian(holder.address);
      expect(epoch).to.equal(1n);
      expect(gs).to.deep.equal([g1.address, g2.address]);
      expect(req).to.equal(2n);
      expect(limit).to.equal(LIMIT);
      expect(await token.isGuardianOf(holder.address, g1.address)).to.equal(true);
      await expect(token.connect(holder).setGuardian([thief.address], 1, 999n))
        .to.be.revertedWithCustomError(token, "GuardiansAlreadySet");
    });

    it("rejects bad setups", async function () {
      const s = token.connect(bob);
      await expect(s.setGuardian([], 1, LIMIT)).to.be.revertedWithCustomError(token, "BadGuardianCount");
      await expect(s.setGuardian([g1.address], 2, LIMIT)).to.be.revertedWithCustomError(token, "BadRequired");
      await expect(s.setGuardian([g1.address], 1, 0)).to.be.revertedWithCustomError(token, "ZeroLimit");
      await expect(s.setGuardian([bob.address], 1, LIMIT)).to.be.revertedWithCustomError(token, "SelfGuardian");
      await expect(s.setGuardian([g1.address, g1.address], 1, LIMIT)).to.be.revertedWithCustomError(token, "DuplicateGuardian");
      await expect(s.setGuardian([ethers.ZeroAddress], 1, LIMIT)).to.be.revertedWithCustomError(token, "ZeroAddressGuardian");
    });

    it("limit blocks big transfer and transferFrom, allows small ones", async function () {
      await token.connect(holder).transfer(bob.address, LIMIT);
      await expect(token.connect(holder).transfer(bob.address, LIMIT + 1n))
        .to.be.revertedWithCustomError(token, "AboveLimit").withArgs(LIMIT + 1n, LIMIT);
      await token.connect(holder).approve(thief.address, 500n);
      await expect(token.connect(thief).transferFrom(holder.address, thief.address, 500n))
        .to.be.revertedWithCustomError(token, "AboveLimit");
    });

    it("request -> escrow -> 2 approvals -> execute", async function () {
      await expect(token.connect(holder).requestTransfer(bob.address, 500n))
        .to.emit(token, "TransferRequested").withArgs(0, holder.address, bob.address, 500n);
      expect(await token.balanceOf(holder.address)).to.equal(500n);
      expect(await token.balanceOf(await token.getAddress())).to.equal(500n);
      expect(await token.escrowedOf(holder.address)).to.equal(500n);

      await token.connect(g1).approveTransfer(0);
      await expect(token.connect(holder).executeTransfer(0))
        .to.be.revertedWithCustomError(token, "NotEnoughGuardianApproval").withArgs(0, 1, 2);
      await token.connect(g2).approveTransfer(0);
      await token.connect(holder).executeTransfer(0);

      expect(await token.balanceOf(bob.address)).to.equal(500n);
      expect(await token.escrowedOf(holder.address)).to.equal(0n);
      await expect(token.connect(holder).executeTransfer(0))
        .to.be.revertedWithCustomError(token, "RequestClosed");
    });

    it("blocks strangers and double approvals", async function () {
      await token.connect(holder).requestTransfer(bob.address, 500n);
      await expect(token.connect(thief).approveTransfer(0))
        .to.be.revertedWithCustomError(token, "NotGuardian");
      await token.connect(g1).approveTransfer(0);
      await expect(token.connect(g1).approveTransfer(0))
        .to.be.revertedWithCustomError(token, "AlreadyApprovedTransfer");
      await token.connect(g2).approveTransfer(0);
      await expect(token.connect(thief).executeTransfer(0))
        .to.be.revertedWithCustomError(token, "NotHolderOrGuardian");
    });

    it("holder can cancel and gets tokens back", async function () {
      await token.connect(holder).requestTransfer(bob.address, 500n);
      await expect(token.connect(g1).cancelTransfer(0))
        .to.be.revertedWithCustomError(token, "NotHolder");
      await token.connect(holder).cancelTransfer(0);
      expect(await token.balanceOf(holder.address)).to.equal(1000n);
      expect(await token.escrowedOf(holder.address)).to.equal(0n);
    });

    it("escrowed tokens cannot be spent twice", async function () {
      await token.connect(holder).requestTransfer(bob.address, 1000n);
      await expect(token.connect(holder).transfer(bob.address, 1n))
        .to.be.revertedWithCustomError(token, "BEP20InsufficientBalance");
    });

    it("request needs guardians, a valid recipient and a value", async function () {
      await expect(token.connect(bob).requestTransfer(jon.address, 1n))
        .to.be.revertedWithCustomError(token, "NoGuardian");
      await expect(token.connect(holder).requestTransfer(await token.getAddress(), 1n))
        .to.be.revertedWithCustomError(token, "BadRecipient");
      await expect(token.connect(holder).requestTransfer(bob.address, 0))
        .to.be.revertedWithCustomError(token, "ZeroValue");
      await expect(token.connect(g1).approveTransfer(99))
        .to.be.revertedWithCustomError(token, "UnknownRequest");
    });
  });
  /* -------------------------------------------------------------- */
  describe("UserMultisig: changing guardians", function () {
    const LIMIT = 100n;

    beforeEach(async function () {
      await token.transfer(holder.address, 1000n);
      await token.connect(holder).setGuardian([g1.address, g2.address], 2, LIMIT);
    });

    it("with current guardians' approval: refund + old requests expire", async function () {
      await token.connect(holder).requestTransfer(bob.address, 300n);
      await token.connect(holder).requestTransfer(bob.address, 200n);
      await token.connect(g1).approveTransfer(0);

      await token.connect(holder).proposeGuardianChange([g1.address, bob.address], 1, 50n);
      await expect(token.connect(holder).executeGuardianChange())
        .to.be.revertedWithCustomError(token, "ChangeNotReady");
      await expect(token.connect(bob).approveGuardianChange(holder.address))
        .to.be.revertedWithCustomError(token, "NotGuardian");
      await token.connect(g1).approveGuardianChange(holder.address);
      await expect(token.connect(g1).approveGuardianChange(holder.address))
        .to.be.revertedWithCustomError(token, "AlreadyApprovedChange");
      await token.connect(g2).approveGuardianChange(holder.address);
      await expect(token.connect(holder).executeGuardianChange())
        .to.emit(token, "EscrowRefunded").withArgs(holder.address, 500n);

      expect(await token.balanceOf(holder.address)).to.equal(1000n);
      expect(await token.escrowedOf(holder.address)).to.equal(0n);
      await expect(token.connect(g2).approveTransfer(0)).to.be.revertedWithCustomError(token, "RequestExpired");
      await expect(token.connect(holder).cancelTransfer(1)).to.be.revertedWithCustomError(token, "RequestExpired");

      expect(await token.isGuardianOf(holder.address, g2.address)).to.equal(false);
      expect(await token.isGuardianOf(holder.address, bob.address)).to.equal(true);
      await expect(token.connect(holder).transfer(bob.address, 51n)).to.be.revertedWithCustomError(token, "AboveLimit");
    });

    it("holder alone after 7 days (lost guardian keys)", async function () {
      await token.connect(holder).proposeGuardianChange([bob.address], 1, LIMIT);
      await time.increase(7 * 24 * 3600 - 10);
      await expect(token.connect(holder).executeGuardianChange())
        .to.be.revertedWithCustomError(token, "ChangeNotReady");
      await time.increase(10);
      await token.connect(holder).executeGuardianChange();
      expect(await token.isGuardianOf(holder.address, bob.address)).to.equal(true);
    });

    it("a guardian can stop a thief who waits 7 days", async function () {
      await token.connect(holder).proposeGuardianChange([], 0, 0);
      await expect(token.connect(thief).cancelGuardianChange(holder.address))
        .to.be.revertedWithCustomError(token, "NotHolderOrGuardian");
      await token.connect(g1).cancelGuardianChange(holder.address);
      await time.increase(8 * 24 * 3600);
      await expect(token.connect(holder).executeGuardianChange())
        .to.be.revertedWithCustomError(token, "NoPendingChange");
    });

    it("old votes do not carry over to a new proposal", async function () {
      await token.connect(holder).proposeGuardianChange([bob.address], 1, LIMIT);
      await token.connect(g1).approveGuardianChange(holder.address);
      await token.connect(g2).approveGuardianChange(holder.address);
      await token.connect(holder).proposeGuardianChange([thief.address], 1, LIMIT);
      await expect(token.connect(holder).executeGuardianChange())
        .to.be.revertedWithCustomError(token, "ChangeNotReady");
    });

    it("removing guardians removes the limit; can set up again", async function () {
      await expect(token.connect(holder).proposeGuardianChange([], 1, 0))
        .to.be.revertedWithCustomError(token, "RemovalNeedsZero");
      await token.connect(holder).proposeGuardianChange([], 0, 0);
      await token.connect(g1).approveGuardianChange(holder.address);
      await token.connect(g2).approveGuardianChange(holder.address);
      await token.connect(holder).executeGuardianChange();
      expect(await token.hasGuardian(holder.address)).to.equal(false);
      await token.connect(holder).transfer(bob.address, 900n);
      await token.connect(holder).setGuardian([g1.address], 1, LIMIT);
    });

    it("needs guardians to propose", async function () {
      await expect(token.connect(bob).proposeGuardianChange([g1.address], 1, LIMIT))
        .to.be.revertedWithCustomError(token, "NoGuardian");
    });
  });
});
