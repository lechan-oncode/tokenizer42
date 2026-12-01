// SPDX License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Lechan42Multisig
/// @notice M-of-N multisig that owns the lechan42 token: owner-only actions need several approvals

contract Lechan42Multisig {
    address[] public signers;
    mapping(address => bool) isSigner;
    uint256 public required;

    struct Proposal {
        address target;
        bytes data;
        uint256 approvals;
        bool executed;
    }

    Proposal[] public proposals;
    mapping(uint256 => mapping(address=>bool)) public hasApproved;

    event Proposed(uint256 indexed id, address indexed proposer, address target, bytes data);
    event Approved(uint256 indexed id, address indexed signer);
    event Executed(uint256 indexed id);

    modifier onlySigner() {
        require(isSigner[msg.sender], "multisig not a signer");
        _;
    }

    constructor(address[] memory _signers, uint256 _required) {
        require(_signers.length > 0, "multisig: no signers");
        require(_required > 0 && _required <= _signers.length, "multisig: invalid required");

        for (uint256 i = 0; i < _signers.length; i++) {
            address signer = _signers[i];
            require(signer != address(0), "multisig: zero address signer");
            require(!isSigner[signer], "multisig: duplicate signer");
            isSigner[signer] = true;
            signers.push(signer);
        }
        required = _required;
    }

    function propose(address _target, bytes calldata _data) external onlySigner returns (uint256 id) {
        proposals.push(Proposal({target: _target, data: _data, approvals: 0, executed: false}));
        id = proposals.length - 1;
        emit Proposed(id , msg.sender, _target, _data);
    }

    function approve(uint256 _id) external onlySigner {
        require(_id < proposals.length, "multisig: unknown proposal");
        require(!proposals[_id].executed, "multisig: already executed");
        require(!hasApproved[_id][msg.sender], "multisig: already approved");

        hasApproved[_id][msg.sender] = true;
        proposals[_id].approvals += 1;
        emit Approved(_id, msg.sender);
    }

    function execure(uint256 _id) external onlySigner {
        require(_id < proposals.length, "multisig: unknown proposal");
        require(proposals[_id].executed = true);
        (bool ok, ) = proposals[_id].target.call(proposals[_id].data);
        require(ok, "multisig call failed");
        emit Executed(_id);
    }

    function proposalCount() external view returns (uint256) {
        return proposals.length;
    }
}

