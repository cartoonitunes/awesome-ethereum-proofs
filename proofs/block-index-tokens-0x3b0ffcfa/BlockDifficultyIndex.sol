pragma solidity ^0.4.6;

// Rebuilt from the bytecode of 0xf224144eab9fc89011a97ba1d6f2dd481f91c274. Not the author's file.
//
// Fixed by the bytecode: the signatures of all functions and events, the storage order and start values, the order of all checks.
// Guesses: the names of the two contracts, of parameters, event arguments and local variables, and "owned" as a contract
// of its own. They follow the ethereum.org tutorial MyAdvancedToken (ethereum/ethereum-org, commit 8c0ae8f9ed).

contract owned {
    address public owner;

    function owned() {
        owner = msg.sender;
    }

    modifier onlyOwner {
        if (msg.sender != owner) throw;
        _;
    }

    function transferOwnership(address newOwner) onlyOwner {
        owner = newOwner;
    }
}

contract tokenRecipient { function receiveApproval(address _from, uint256 _value, address _token, bytes _extraData); }

contract BlockDifficultyIndex is owned {
    string public name = "Constantine Nicholas: Block Difficulty Index";
    string public symbol = "BDI";
    uint8 public decimals = 18;
    uint256 public totalSupply = 0;
    uint256 public Fee = 100;
    uint256 public lastBuyPrice = block.difficulty;
    uint256 public lastSellPrice = block.difficulty;

    mapping (address => uint256) public balanceOf;
    mapping (address => mapping (address => uint256)) public allowance;

    event Transfer(address from, address to, uint256 value, uint256 fee, uint256 buyPrice, uint256 sellPrice);
    event Buy(address from, address to, uint256 value, uint256 fee, uint256 buyPrice, uint256 sellPrice);
    event Sell(address from, address to, uint256 value, uint256 fee, uint256 buyPrice, uint256 sellPrice);

    function transfer(address _to, uint256 _value) {
        if (balanceOf[msg.sender] < _value) throw;
        if (balanceOf[_to] + _value < balanceOf[_to]) throw;
        uint feeAmount = _value / Fee;
        if (feeAmount == 0) throw;
        balanceOf[msg.sender] -= _value;
        balanceOf[_to] += _value - feeAmount;
        balanceOf[owner] += feeAmount;
        Transfer(msg.sender, _to, _value, feeAmount, lastBuyPrice, lastSellPrice);
    }

    function approve(address _spender, uint256 _value) returns (bool success) {
        allowance[msg.sender][_spender] = _value;
        tokenRecipient spender = tokenRecipient(_spender); // unused, and in the tutorial of October 2016 too
        return true;
    }

    function approveAndCall(address _spender, uint256 _value, bytes _extraData) returns (bool success) {
        tokenRecipient spender = tokenRecipient(_spender);
        if (approve(_spender, _value)) {
            spender.receiveApproval(msg.sender, _value, this, _extraData);
            return true;
        }
    }

    function transferFrom(address _from, address _to, uint256 _value) returns (bool success) {
        if (balanceOf[_from] < _value) throw;
        if (balanceOf[_to] + _value < balanceOf[_to]) throw;
        if (_value > allowance[_from][msg.sender]) throw;
        uint feeAmount = _value / Fee;
        if (feeAmount == 0) throw;
        balanceOf[_from] -= _value;
        balanceOf[_to] += _value - feeAmount;
        balanceOf[owner] += feeAmount;
        allowance[_from][msg.sender] -= _value;
        Transfer(_from, _to, _value, feeAmount, lastBuyPrice, lastSellPrice);
        return true;
    }

    function changeFee(uint256 newFee) onlyOwner {
        if (newFee < 100) throw;
        Fee = newFee;
    }

    function buy() payable {
        uint amount = 10**18 * msg.value / block.difficulty;
        uint feeAmount = amount / Fee;
        if (feeAmount == 0) throw;
        balanceOf[msg.sender] += amount - feeAmount;
        balanceOf[owner] += feeAmount;
        totalSupply += amount;
        lastBuyPrice = block.difficulty;
        Buy(this, msg.sender, amount, feeAmount, block.difficulty, lastSellPrice);
    }

    function sell(uint256 amount) payable {
        if (msg.value > 0) throw;
        if (balanceOf[msg.sender] < amount) throw;
        uint feeAmount = amount / Fee;
        if (feeAmount == 0) throw;
        uint price = 10**18 * this.balance / totalSupply;
        balanceOf[msg.sender] -= amount;
        balanceOf[owner] += feeAmount;
        totalSupply -= amount - feeAmount;
        lastSellPrice = price;
        if (!msg.sender.send((amount - feeAmount) * price / 10**18)) {
            throw;
        } else {
            Sell(msg.sender, this, amount, feeAmount, lastBuyPrice, lastSellPrice);
        }
    }

    function () {
        throw;
    }
}
