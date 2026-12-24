pragma solidity ^0.4.21;

// Rebuilt from the bytecode of 0x04f3e35cba2bd70d2c37455c410e39826e7c8039. Not the author's file.
//
// Fixed by the bytecode: the signatures of all functions and of the events it emits, the storage order, the order of all checks,
// parameters and local variables, and the constants.
// Guesses: the contract's name, and the names of parameters, local variables and internal functions.
// They follow the two public texts this contract resembles: ReferenceToken in jacquesd/eip777 (commit 47c43f3)
// and TokenERC20 in the ethereum.org token tutorial (ethereum/ethereum-org, commit 8f2552d737).

interface ERC777TokensSender {
    function tokensToSend(address operator, address from, address to, uint amount, bytes userData, bytes operatorData) public;
}

interface ERC777TokensRecipient {
    function tokensReceived(address operator, address from, address to, uint amount, bytes userData, bytes operatorData) public;
}

contract ERC820Registry {
    function getInterfaceImplementer(address addr, bytes32 iHash) public constant returns (address);
    function setInterfaceImplementer(address addr, bytes32 iHash, address implementer) public;
}

contract ReferenceToken {
    string public name;
    string public symbol;
    uint8 public decimals = 18;
    uint256 public totalSupply;
    mapping (address => uint256) public balanceOf;
    mapping (address => mapping (address => uint256)) public allowance;

    ERC820Registry erc820Registry = ERC820Registry(0x991a1bcb077599290d7305493c9A630c20f8b798);

    uint256 public granularity = 1;
    mapping (address => mapping (address => bool)) public isOperatorFor;

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Sent(
        address indexed operator,
        address indexed from,
        address indexed to,
        uint256 amount,
        bytes userData,
        bytes operatorData
    );
    event AuthorizedOperator(address indexed operator, address indexed tokenHolder);
    event RevokedOperator(address indexed operator, address indexed tokenHolder);

    function ReferenceToken(string _name, string _symbol, uint256 _initialSupply, uint256 _granularity) public {
        name = _name;
        symbol = _symbol;
        totalSupply = _initialSupply * 10 ** 18; // the counter only: no balance is credited
        granularity = _granularity > 0 ? _granularity : 1;

        setInterfaceImplementation("ERC20", this);
        setInterfaceImplementation("ERC777", this);
    }

    function send(address _to, uint256 _amount) public {
        doSend(msg.sender, _to, _amount, 0x0, "", "", true);
    }

    function send(address _to, uint256 _amount, bytes _userData) public {
        doSend(msg.sender, _to, _amount, 0x0, _userData, "", true);
    }

    // The keys are in the other order than in the reference token, where it is [_operator][msg.sender].
    function authorizeOperator(address _operator) public {
        isOperatorFor[msg.sender][_operator] = true;
        AuthorizedOperator(_operator, msg.sender);
    }

    function revokeOperator(address _operator) public {
        isOperatorFor[msg.sender][_operator] = false;
        RevokedOperator(_operator, msg.sender);
    }

    function operatorSend(address _from, address _to, uint256 _amount, bytes _userData, bytes _operatorData) public {
        require(isOperatorFor[msg.sender][_from]);
        doSend(_from, _to, _amount, msg.sender, _userData, _operatorData, true);
    }

    // No return value on chain, as in the ethereum.org tutorial of that month.
    function transfer(address _to, uint256 _amount) public {
        doSend(msg.sender, _to, _amount, 0x0, "", "", false);
    }

    function transferFrom(address _from, address _to, uint256 _amount) public returns (bool success) {
        require(_amount <= allowance[_from][msg.sender]);
        allowance[_from][msg.sender] -= _amount;
        doSend(_from, _to, _amount, 0x0, "", "", false);
        return true;
    }

    // No Approval event on chain.
    function approve(address _spender, uint256 _amount) public returns (bool success) {
        allowance[msg.sender][_spender] = _amount;
        return true;
    }

    function doSend(
        address _from,
        address _to,
        uint256 _amount,
        address _operator,
        bytes _userData,
        bytes _operatorData,
        bool _preventLocking
    )
        internal
    {
        require(_amount % granularity == 0);
        require(_to != 0x0);
        require(balanceOf[_from] >= _amount);
        require(balanceOf[_to] + _amount > balanceOf[_to]);

        if (_preventLocking) {
            address senderImplementation = interfaceAddr(_from, "ERC777TokensSender");
            if (senderImplementation != 0) {
                ERC777TokensSender(senderImplementation).tokensToSend(
                    _operator, _from, _to, _amount, _userData, _operatorData);
            }

            address recipientImplementation = interfaceAddr(_to, "ERC777TokensRecipient");
            if (recipientImplementation != 0) {
                ERC777TokensRecipient(recipientImplementation).tokensReceived(
                    _operator, _from, _to, _amount, _userData, _operatorData);
            } else {
                require(isRegularAddress(_to));
            }
        }

        uint previousBalances = balanceOf[_from] + balanceOf[_to];
        balanceOf[_from] -= _amount;
        balanceOf[_to] += _amount;
        Transfer(_from, _to, _amount);
        Sent(_operator, _from, _to, _amount, _userData, _operatorData);
        assert(balanceOf[_from] + balanceOf[_to] == previousBalances);
    }

    function isRegularAddress(address _addr) internal constant returns (bool) {
        if (_addr == 0) { return false; }
        uint size;
        assembly { size := extcodesize(_addr) }
        return size == 0;
    }

    function setInterfaceImplementation(string _ifaceLabel, address _impl) internal {
        bytes32 ifaceHash = keccak256(_ifaceLabel);
        erc820Registry.setInterfaceImplementer(this, ifaceHash, _impl);
    }

    function interfaceAddr(address _addr, string _ifaceLabel) internal constant returns (address) {
        bytes32 ifaceHash = keccak256(_ifaceLabel);
        return erc820Registry.getInterfaceImplementer(_addr, ifaceHash);
    }
}
