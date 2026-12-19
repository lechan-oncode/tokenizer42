// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IBEP20Errors {
    error BEP20InsufficientBalance(address sender, uint256 balance, uint256 needed);
    error BEP20InvalidSender(address sender);
    error BEP20InvalidReceiver(address receiver);
    error BEP20InsufficientAllowance(address spender, uint256 allowance, uint256 needed);
    error BEP20InvalidApprover(address approver);
    error BEP20InvalidSpender(address spender);
}

interface IBEP20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address _owner) external view returns (uint256 balance);
    function transfer(address _to, uint256 _value) external returns (bool success);
    function getOwner() external view returns (address);
    function transferFrom(address _from, address _to, uint256 _value) external returns (bool success);
    function approve(address _spender, uint256 _value) external returns (bool success);
    function allowance(address _owner, address _spender) external view returns (uint256 remaining);
    event Transfer(address indexed _from, address indexed _to, uint256 _value);
    event Approval(address indexed _owner, address indexed _spender, uint256 _value);
}

interface IBEP20Metadata is IBEP20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) { return msg.sender; }
    function _msgData() internal view virtual returns (bytes calldata) { return msg.data; }
    function _contextSuffixLength() internal view virtual returns (uint256) { return 0; }
}

abstract contract Ownable is Context {
    address private _owner;
    error OwnableUnauthorizedAccount(address account);
    error OwnableInvalidOwner(address owner);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    constructor(address initialOwner) {
        if (initialOwner == address(0)) revert OwnableInvalidOwner(address(0));
        _transferOwnership(initialOwner);
    }
    modifier onlyOwner { _checkOwner(); _; }
    function owner() public view virtual returns (address) { return _owner; }
    function _checkOwner() internal view virtual {
        if (owner() != _msgSender()) revert OwnableUnauthorizedAccount(_msgSender());
    }
    function renounceOwnership() public virtual onlyOwner { _transferOwnership(address(0)); }
    function transferOwnership(address newOwner) public virtual onlyOwner {
        if (newOwner == address(0)) revert OwnableInvalidOwner(address(0));
        _transferOwnership(newOwner);
    }
    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

abstract contract BEP20 is Context, Ownable, IBEP20, IBEP20Metadata, IBEP20Errors {
    mapping(address account => uint256) private _balance;
    mapping(address account => mapping(address spender => uint256)) private _allowance;
    uint256 private _totalSupply;
    string private _name;
    string private _symbol;
    constructor(string memory name_, string memory symbol_) { _name = name_; _symbol = symbol_; }
    function name() public view virtual returns (string memory) { return _name; }
    function symbol() public view virtual returns (string memory) { return _symbol; }
    function getOwner() public view virtual returns (address) { return owner(); }
    function decimals() public view virtual returns (uint8) { return 18; }
    function totalSupply() public view virtual returns (uint256) { return _totalSupply; }
    function balanceOf(address _owner) public view returns (uint256 balance) { return _balance[_owner]; }
    function transfer(address _to, uint256 _value) public returns (bool success) {
        _transfer(_msgSender(), _to, _value); return true;
    }
    function transferFrom(address _from, address _to, uint256 _value) public returns (bool success) {
        _spendAllowance(_from, _msgSender(), _value); _transfer(_from, _to, _value); return true;
    }
    function approve(address _spender, uint256 _value) public returns (bool success) {
        _approve(_msgSender(), _spender, _value); return true;
    }
    function allowance(address _owner, address _spender) public view returns (uint256 remaining) {
        return _allowance[_owner][_spender];
    }
    function _transfer(address _from, address _to, uint256 _value) internal virtual {
        if (_from == address(0)) revert BEP20InvalidSender(address(0));
        if (_to == address(0)) revert BEP20InvalidReceiver(address(0));
        _update(_from, _to, _value);
    }
    function _update(address _from, address _to, uint256 _value) internal virtual {
        if (_from == address(0)) { _totalSupply += _value; }
        else {
            uint256 _fromBalance = _balance[_from];
            if (_fromBalance < _value) revert BEP20InsufficientBalance(_from, _fromBalance, _value);
            unchecked { _balance[_from] = _fromBalance - _value; }
        }
        if (_to == address(0)) { unchecked { _totalSupply -= _value; } }
        else { unchecked { _balance[_to] += _value; } }
        emit Transfer(_from, _to, _value);
    }
    function _mint(address account, uint256 _value) internal virtual {
        if (account == address(0)) revert BEP20InvalidReceiver(address(0));
        _update(address(0), account, _value);
    }
    function _burn(address account, uint256 _value) internal {
        if (account == address(0)) revert BEP20InvalidSender(address(0));
        _update(account, address(0), _value);
    }
    function _approve(address _owner, address _spender, uint256 _value) internal { _approve(_owner, _spender, _value, true); }
    function _approve(address _owner, address _spender, uint256 _value, bool emitEvent) internal virtual {
        if (_owner == address(0)) revert BEP20InvalidApprover(address(0));
        if (_spender == address(0)) revert BEP20InvalidSpender(address(0));
        _allowance[_owner][_spender] = _value;
        if (emitEvent) emit Approval(_owner, _spender, _value);
    }
    function _spendAllowance(address _owner, address _spender, uint256 _value) internal virtual {
        uint256 currentAllowance = allowance(_owner, _spender);
        if (currentAllowance < type(uint256).max) {
            if (currentAllowance < _value) revert BEP20InsufficientAllowance(_spender, currentAllowance, _value);
            unchecked { _approve(_owner, _spender, currentAllowance - _value, false); }
        }
    }
}

abstract contract BEP20Token is BEP20 {
    uint256 public constant MAX_SUPPLY = 42_000_000 * 10 ** 18;
    uint256 public constant INITIAL_SUPPLY = 1_000_000 * 10 ** 18;
    error BEP20CapExceeded(uint256 requested, uint256 cap);
    constructor() BEP20("Lechan42", "LC42") Ownable(_msgSender()) { _mint(_msgSender(), INITIAL_SUPPLY); }
    function burn(uint256 _value) public { _burn(_msgSender(), _value); }
    function burnFrom(address account, uint256 _value) public {
        _spendAllowance(account, _msgSender(), _value); _burn(account, _value);
    }
    function _mint(address account, uint256 _value) internal virtual override {
        if (totalSupply() + _value > MAX_SUPPLY) revert BEP20CapExceeded(totalSupply() + _value, MAX_SUPPLY);
        super._mint(account, _value);
    }
}

abstract contract AdminMultisig is Context {
    uint256 public constant SIGNER_COUNT = 3;
    uint256 public constant REQUIRED = 2;
    address[] public signers;
    mapping(address => bool) public isSigner;
    uint256 public signerEpoch;
    error AdminMultisigNotSigner(address caller);
    error AdminMultisigAlreadyExecuted(bytes32 id);
    error AdminMultisigNotEnoughApprovals(bytes32 id, uint256 have, uint256 need);
    error AdminMultisigWrongSignerCount(uint256 given, uint256 expected);
    error AdminMultisigZeroAddressSigner();
    error AdminMultisigDuplicateSigner(address signer);
    error AdminMultisigAlreadyApproved(bytes32 id, address signer);
    error AdminMultisigNotApproved(bytes32 id, address signer);
    error AdminMultisigOldIsNotSigner(address signer);
    error AdminMultisigNewIsAlreadySigner(address signer);
    mapping(bytes32 => mapping(address => bool)) public approved;
    mapping(bytes32 => uint256) public approvals;
    mapping(bytes32 => bool) public executed;
    event ActionApproved(bytes32 indexed id, address indexed signer);
    event ActionRevoked(bytes32 indexed id, address indexed signer);
    event ActionExecuted(bytes32 indexed id);
    event SignerReplaced(address indexed oldSigner, address indexed newSigner, uint256 newEpoch);
    modifier onlySigner() {
        if (!isSigner[_msgSender()]) revert AdminMultisigNotSigner(_msgSender());
        _;
    }
    modifier requiresApprovals(bytes32 _id) {
        if (executed[_id]) revert AdminMultisigAlreadyExecuted(_id);
        if (approvals[_id] < REQUIRED) revert AdminMultisigNotEnoughApprovals(_id, approvals[_id], REQUIRED);
        executed[_id] = true;
        emit ActionExecuted(_id);
        _;
    }
    constructor(address[] memory _signers) {
        if (_signers.length != SIGNER_COUNT) revert AdminMultisigWrongSignerCount(_signers.length, SIGNER_COUNT);
        for (uint256 i = 0; i < _signers.length; i++) {
            address signer = _signers[i];
            if (signer == address(0)) revert AdminMultisigZeroAddressSigner();
            if (isSigner[signer]) revert AdminMultisigDuplicateSigner(signer);
            isSigner[signer] = true;
            signers.push(signer);
        }
    }
    function getSigners() external view returns (address[] memory) { return signers; }
    function approveAction(bytes32 _id) external onlySigner {
        if (executed[_id]) revert AdminMultisigAlreadyExecuted(_id);
        if (approved[_id][_msgSender()]) revert AdminMultisigAlreadyApproved(_id, _msgSender());
        approved[_id][_msgSender()] = true;
        approvals[_id] += 1;
        emit ActionApproved(_id, _msgSender());
    }
    function revokeAction(bytes32 _id) external onlySigner {
        if (executed[_id]) revert AdminMultisigAlreadyExecuted(_id);
        if (!approved[_id][_msgSender()]) revert AdminMultisigNotApproved(_id, _msgSender());
        approved[_id][_msgSender()] = false;
        approvals[_id] -= 1;
        emit ActionRevoked(_id, _msgSender());
    }
    function _actionId(string memory _label, bytes memory _details, uint256 _nonce) internal view returns (bytes32) {
        return keccak256(abi.encode(address(this), signerEpoch, _label, _details, _nonce));
    }
    function replaceSignerActionId(address _old, address _new, uint256 _nonce) public view returns (bytes32) {
        return _actionId("replaceSigner", abi.encode(_old, _new), _nonce);
    }
    function replaceSigner(address _old, address _new, uint256 _nonce)
        external onlySigner requiresApprovals(replaceSignerActionId(_old, _new, _nonce))
    {
        if (!isSigner[_old]) revert AdminMultisigOldIsNotSigner(_old);
        if (_new == address(0)) revert AdminMultisigZeroAddressSigner();
        if (isSigner[_new]) revert AdminMultisigNewIsAlreadySigner(_new);
        isSigner[_old] = false;
        isSigner[_new] = true;
        for (uint256 i = 0; i < signers.length; i++) {
            if (signers[i] == _old) { signers[i] = _new; break; }
        }
        signerEpoch += 1;
        emit SignerReplaced(_old, _new, signerEpoch);
    }
}

abstract contract UserMultisig is Context {
    error GuardiansAlreadySet(address holder);
    error BadGuardianCount(uint256 given);
    error BadRequired(uint256 required, uint256 guardianCount);
    error ZeroLimit();
    error ZeroAddressGuardian();
    error SelfGuardian(address holder);
    error DuplicateGuardian(address guardian);
    error AboveLimit(uint256 value, uint256 limit);
    error NoGuardian(address holder);
    error BadRecipient(address to);
    error ZeroValue();
    error UnknownRequest(uint256 id);
    error RequestClosed(uint256 id);
    error NotGuardian(address caller);
    error NotHolder(address caller);
    error NotHolderOrGuardian(address caller);
    error AlreadyApprovedTransfer(uint256 id, address guardian);
    error NotEnoughGuardianApproval(uint256 id, uint256 have, uint256 need);
    error RequestExpired(uint256 id);
    error RemovalNeedsZero();
    error NoPendingChange(address holder);
    error AlreadyApprovedChange(address holder, address guardian);
    error ChangeNotReady(uint256 approvals, uint256 required, uint256 readyAt);
    uint256 public constant MAX_GUARDIANS = 5;
    uint256 public constant GUARDIAN_CHANGE_DELAY = 7 days;
    struct GuardianConfig {
        address[] guardians;
        uint256 required;
        uint256 limit;
        uint256 epoch;         // +1 at every guardian change: old requests die
    }
    struct TransferRequest {
        address holder;
        address to;
        uint256 value;
        uint256 required;      // snapshot
        uint256 approvals;
        uint256 epoch;         // holder's epoch when created
        bool done;
    }

    struct GuardianChange {
        address[] guardians;   // the NEW list (empty = remove protection)
        uint256 required;
        uint256 limit;
        uint256 approvals;     // yes votes from CURRENT guardians
        uint256 proposedAt;    // 0 = nothing pending
        uint256 nonce;         // new proposal = fresh votes
    }
    TransferRequest[] public transferRequests;
    mapping(address => uint256) public escrowedOf;
    mapping(uint256 => mapping(address => bool)) public guardianApproved;
    mapping(address => GuardianConfig) internal guardianConfig;
    mapping(address => mapping(address => bool)) public isGuardianOf;
    mapping(address => GuardianChange) internal guardianChange;
    mapping(address => mapping(uint256 => mapping(address => bool))) public guardianChangeApproved; // [holder][nonce][guardian]
    mapping(address => uint256) public guardianChangeNonce;
    event GuardiansSet(address indexed holder, address[] guardians, uint256 required, uint256 limit, uint256 epoch);
    event TransferRequested(uint256 indexed id, address indexed holder, address indexed to, uint256 value);
    event TransferApproved(uint256 indexed id, address indexed guardian);
    event TransferExecuted(uint256 indexed id);
    event TransferCancelled(uint256 indexed id);
    event GuardianChangeProposed(address indexed holder, uint256 nonce);
    event GuardianChangeApproved(address indexed holder, uint256 nonce, address indexed guardian);
    event GuardianChangeCancelled(address indexed holder, uint256 nonce, address indexed by);
    event EscrowRefunded(address indexed holder, uint256 value);
    function hasGuardian(address _holder) public view returns (bool) { return guardianConfig[_holder].guardians.length > 0; }
    function getGuardian(address _holder) external view returns (address[] memory guardians, uint256 required, uint256 limit, uint256 epoch) {
        GuardianConfig storage c = guardianConfig[_holder];
        return (c.guardians, c.required, c.limit, c.epoch);
    }

    function getGuardianChange(address _holder)
        external view returns (address[] memory guardians, uint256 required, uint256 limit, uint256 approvals, uint256 proposedAt, uint256 nonce)
    {
        GuardianChange storage p = guardianChange[_holder];
        return (p.guardians, p.required, p.limit, p.approvals, p.proposedAt, p.nonce);
    }
    function setGuardian(address[] calldata _guardians, uint256 _required, uint256 _limit) external {
        if (hasGuardian(_msgSender())) revert GuardiansAlreadySet(_msgSender());
        if (_guardians.length == 0) revert BadGuardianCount(0);
        _validateGuardians(_msgSender(), _guardians, _required, _limit);
        _applyGuardians(_msgSender(), _guardians, _required, _limit);
    }
    function _validateGuardians(address _holder, address[] memory _guardians, uint256 _required, uint256 _limit) internal pure {
        if (_guardians.length > MAX_GUARDIANS) revert BadGuardianCount(_guardians.length);
        if (_required == 0 || _required > _guardians.length) revert BadRequired(_required, _guardians.length);
        if (_limit == 0) revert ZeroLimit();
        for (uint256 i = 0; i < _guardians.length; i++) {
            address g = _guardians[i];
            if (g == address(0)) revert ZeroAddressGuardian();
            if (g == _holder) revert SelfGuardian(_holder);
            for (uint256 j = 0; j < i; j++) {
                if (g == _guardians[j]) revert DuplicateGuardian(g);
            }
        }
    }
    function _applyGuardians(address _holder, address[] memory _guardians, uint256 _required, uint256 _limit) internal {
        GuardianConfig storage c = guardianConfig[_holder];
        for (uint256 i = 0; i < c.guardians.length; i++) isGuardianOf[_holder][c.guardians[i]] = false;
        for (uint256 i = 0; i < _guardians.length; i++) isGuardianOf[_holder][_guardians[i]] = true;
        c.guardians = _guardians;
        c.required = _required;
        c.limit = _limit;
        c.epoch += 1;                                        // every pending request dies
        emit GuardiansSet(_holder, _guardians, _required, _limit, c.epoch);

        uint256 locked = escrowedOf[_holder];                // refund ALL locked tokens
        if (locked > 0) {
            escrowedOf[_holder] = 0;
            emit EscrowRefunded(_holder, locked);
            _escrowMove(address(this), _holder, locked);     // O(1): one move, no loop
        }
    }
    function _checkGuardianLimit(address _from, uint256 _value) internal view {
        if (hasGuardian(_from)) {
            uint256 limit = guardianConfig[_from].limit;
            if (_value > limit) revert AboveLimit(_value, limit);
        }
    }
    function _escrowMove(address _from, address _to, uint256 _value) internal virtual;
    function requestTransfer(address _to, uint256 _value) external returns (uint256 id) {
        if (!hasGuardian(_msgSender())) revert NoGuardian(_msgSender());
        if (_to == address(0) || _to == address(this)) revert BadRecipient(_to);
        if (_value == 0) revert ZeroValue();
        id = transferRequests.length;
        transferRequests.push(TransferRequest({holder: _msgSender(), to: _to, value: _value,
            required: guardianConfig[_msgSender()].required, approvals: 0,
            epoch: guardianConfig[_msgSender()].epoch, done: false}));
        escrowedOf[_msgSender()] += _value;
        emit TransferRequested(id, _msgSender(), _to, _value);
        _escrowMove(_msgSender(), address(this), _value);
    }
    function _liveRequest(uint256 _id) internal view returns (TransferRequest storage r) {
        if (_id >= transferRequests.length) revert UnknownRequest(_id);
        r = transferRequests[_id];
        if (r.done) revert RequestClosed(_id);
        if (r.epoch != guardianConfig[r.holder].epoch) revert RequestExpired(_id);   // already refunded
    }
    function approveTransfer(uint256 _id) external {
        TransferRequest storage r = _liveRequest(_id);
        if (!isGuardianOf[r.holder][_msgSender()]) revert NotGuardian(_msgSender());
        if (guardianApproved[_id][_msgSender()]) revert AlreadyApprovedTransfer(_id, _msgSender());
        guardianApproved[_id][_msgSender()] = true;
        r.approvals += 1;
        emit TransferApproved(_id, _msgSender());
    }
    function executeTransfer(uint256 _id) external {
        TransferRequest storage r = _liveRequest(_id);
        if (_msgSender() != r.holder && !isGuardianOf[r.holder][_msgSender()]) revert NotHolderOrGuardian(_msgSender());
        if (r.approvals < r.required) revert NotEnoughGuardianApproval(_id, r.approvals, r.required);
        r.done = true;
        escrowedOf[r.holder] -= r.value;
        emit TransferExecuted(_id);
        _escrowMove(address(this), r.to, r.value);
    }
    function cancelTransfer(uint256 _id) external {
        TransferRequest storage r = _liveRequest(_id);
        if (_msgSender() != r.holder) revert NotHolder(_msgSender());
        r.done = true;
        escrowedOf[r.holder] -= r.value;
        emit TransferCancelled(_id);
        _escrowMove(address(this), r.holder, r.value);
    }

    // ----- Changing (or removing) guardians -----

    /// Holder proposes a new setup. Empty list = remove protection (then 0, 0).
    function proposeGuardianChange(address[] calldata _guardians, uint256 _required, uint256 _limit) external {
        if (!hasGuardian(_msgSender())) revert NoGuardian(_msgSender());
        if (_guardians.length == 0) {
            if (_required != 0 || _limit != 0) revert RemovalNeedsZero();
        } else {
            _validateGuardians(_msgSender(), _guardians, _required, _limit);
        }
        uint256 nonce = ++guardianChangeNonce[_msgSender()];   // old votes don't count
        GuardianChange storage p = guardianChange[_msgSender()];
        p.guardians = _guardians;
        p.required = _required;
        p.limit = _limit;
        p.approvals = 0;
        p.proposedAt = block.timestamp;
        p.nonce = nonce;
        emit GuardianChangeProposed(_msgSender(), nonce);
    }

    /// A CURRENT guardian of `_holder` approves the pending change.
    function approveGuardianChange(address _holder) external {
        GuardianChange storage p = guardianChange[_holder];
        if (p.proposedAt == 0) revert NoPendingChange(_holder);
        if (!isGuardianOf[_holder][_msgSender()]) revert NotGuardian(_msgSender());
        if (guardianChangeApproved[_holder][p.nonce][_msgSender()]) revert AlreadyApprovedChange(_holder, _msgSender());
        guardianChangeApproved[_holder][p.nonce][_msgSender()] = true;
        p.approvals += 1;
        emit GuardianChangeApproved(_holder, p.nonce, _msgSender());
    }

    /// Holder or any current guardian cancels (a guardian stops a thief waiting out 7 days).
    function cancelGuardianChange(address _holder) external {
        GuardianChange storage p = guardianChange[_holder];
        if (p.proposedAt == 0) revert NoPendingChange(_holder);
        if (_msgSender() != _holder && !isGuardianOf[_holder][_msgSender()]) revert NotHolderOrGuardian(_msgSender());
        emit GuardianChangeCancelled(_holder, p.nonce, _msgSender());
        delete guardianChange[_holder];
    }

    /// Apply: enough current guardians approved, OR 7 days passed (lost guardian keys).
    function executeGuardianChange() external {
        GuardianChange storage p = guardianChange[_msgSender()];
        if (p.proposedAt == 0) revert NoPendingChange(_msgSender());
        uint256 need = guardianConfig[_msgSender()].required;
        uint256 readyAt = p.proposedAt + GUARDIAN_CHANGE_DELAY;
        if (p.approvals < need && block.timestamp < readyAt) revert ChangeNotReady(p.approvals, need, readyAt);

        address[] memory newGuardians = p.guardians;   // copy BEFORE delete
        uint256 newRequired = p.required;
        uint256 newLimit = p.limit;
        delete guardianChange[_msgSender()];

        _applyGuardians(_msgSender(), newGuardians, newRequired, newLimit);
    }
}

contract Lechan42 is BEP20Token, AdminMultisig, UserMultisig {
    error Lechan42UseMultisig();

    constructor(address[] memory _signers) AdminMultisig(_signers) {}

    function mintActionId(address _to, uint256 _value, uint256 _nonce) public view returns (bytes32) {
        return _actionId("mint", abi.encode(_to, _value), _nonce);
    }
    function transferOwnershipActionId(address _newOwner, uint256 _nonce) public view returns (bytes32) {
        return _actionId("transferOwnership", abi.encode(_newOwner), _nonce);
    }
    function mint(address _to, uint256 _value, uint256 _nonce)
        external onlySigner requiresApprovals(mintActionId(_to, _value, _nonce))
    { _mint(_to, _value); }

    function transferOwnership(address _newOwner, uint256 _nonce)
        external onlySigner requiresApprovals(transferOwnershipActionId(_newOwner, _nonce))
    {
        if (_newOwner == address(0)) revert OwnableInvalidOwner(address(0));
        _transferOwnership(_newOwner);
    }
    /// Block Ownable's single-owner shortcuts
    function transferOwnership(address) public pure override { revert Lechan42UseMultisig(); }
    function renounceOwnership() public pure override { revert Lechan42UseMultisig(); }

    function _transfer(address _from, address _to, uint256 _value) internal override {
        _checkGuardianLimit(_from, _value);
        super._transfer(_from, _to, _value);
    }
    function _escrowMove(address _from, address _to, uint256 _value) internal override {
        BEP20._transfer(_from, _to, _value);
    }
}
