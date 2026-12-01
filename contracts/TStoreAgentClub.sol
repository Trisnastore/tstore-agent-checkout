// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal view of the SPACE ID Agent ID registry (ERC-721, non-transferable).
///         BSC mainnet: 0x60b9262456de011f7d15a54cdd8c48baaa8b022f
interface IAgentIDRegistry {
    function balanceOf(address owner) external view returns (uint256);
}

/// @notice Minimal ERC-20 surface used for order payments (BSC USDT).
interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/// @title TStoreAgentClub
/// @notice Membership and ordering club for T Store, gated by Binance Agent ID (.ai).
///         - Anyone holding an Agent ID (balanceOf > 0 in the official registry) can
///           register as a member.
///         - Members place orders on-chain; the USDT payment moves directly from the
///           member's wallet to the shop wallet inside the same user-signed
///           transaction. This contract NEVER custodies user funds.
///         - Members can check in once per UTC day for loyalty points. Points are a
///           bookkeeping counter only: they are not a token, carry no promised value,
///           and cannot be transferred or redeemed for money.
/// @dev Owner permissions (documented, deliberately narrow):
///        - setProduct: manage the product catalogue (price in USDT smallest units,
///          active flag).
///        - setShopWallet: change the shop's receiving wallet for order payments.
///        - transferOwnership: hand this admin role to another address.
///      The owner CANNOT move user funds, mint anything, pause the contract, or
///      freeze accounts. There is no withdrawal function because the contract
///      holds no balance by design.
contract TStoreAgentClub {
    IAgentIDRegistry public immutable agentIdRegistry;
    IERC20 public immutable usdt;

    address public owner;
    address public shopWallet;

    struct Product {
        uint256 price; // USDT smallest units (BSC USDT has 18 decimals)
        bool active;
    }

    mapping(uint256 => Product) public products;
    mapping(address => bool) public isMember;
    mapping(address => uint256) public memberSince;
    mapping(address => uint256) public lastCheckInDay; // UTC day number
    mapping(address => uint256) public checkInCount;

    uint256 public memberCount;
    uint256 public orderCount;

    struct Order {
        address buyer;
        uint256 productId;
        uint256 amount;
        uint256 timestamp;
    }

    mapping(uint256 => Order) public orders;

    event MemberRegistered(address indexed member, uint256 timestamp);
    event OrderPlaced(uint256 indexed orderId, address indexed buyer, uint256 indexed productId, uint256 amount);
    event CheckedIn(address indexed member, uint256 day, uint256 totalCheckIns);
    event ProductSet(uint256 indexed productId, uint256 price, bool active);
    event ShopWalletSet(address indexed shopWallet);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    modifier onlyMember() {
        require(isMember[msg.sender], "not a member");
        _;
    }

    constructor(address registry_, address usdt_, address shopWallet_) {
        require(registry_ != address(0), "registry zero");
        require(usdt_ != address(0), "usdt zero");
        require(shopWallet_ != address(0), "shop zero");
        agentIdRegistry = IAgentIDRegistry(registry_);
        usdt = IERC20(usdt_);
        shopWallet = shopWallet_;
        owner = msg.sender;
    }

    /// @notice True when the address currently holds an Agent ID.
    function hasAgentId(address account) public view returns (bool) {
        return agentIdRegistry.balanceOf(account) > 0;
    }

    /// @notice Register as a member. Caller must hold an Agent ID.
    function registerMember() external {
        require(!isMember[msg.sender], "already member");
        require(hasAgentId(msg.sender), "no Agent ID");
        isMember[msg.sender] = true;
        memberSince[msg.sender] = block.timestamp;
        memberCount += 1;
        emit MemberRegistered(msg.sender, block.timestamp);
    }

    /// @notice Place an order for an active product. The exact catalogue price is
    ///         pulled from the caller's wallet straight to the shop wallet; the
    ///         caller must have approved this contract for that exact amount in
    ///         their own wallet first (standard ERC-20 approve, set by the user).
    function placeOrder(uint256 productId) external onlyMember returns (uint256 orderId) {
        Product memory product = products[productId];
        require(product.active, "product inactive");
        require(product.price > 0, "product unpriced");
        require(usdt.transferFrom(msg.sender, shopWallet, product.price), "payment failed");
        orderId = orderCount;
        orders[orderId] = Order({
            buyer: msg.sender,
            productId: productId,
            amount: product.price,
            timestamp: block.timestamp
        });
        orderCount += 1;
        emit OrderPlaced(orderId, msg.sender, productId, product.price);
    }

    /// @notice Daily loyalty check-in: once per UTC day, members only.
    function checkIn() external onlyMember {
        uint256 today = block.timestamp / 1 days;
        require(lastCheckInDay[msg.sender] < today, "already checked in today");
        lastCheckInDay[msg.sender] = today;
        checkInCount[msg.sender] += 1;
        emit CheckedIn(msg.sender, today, checkInCount[msg.sender]);
    }

    // ---- Owner administration (see contract notice for the full list) ----

    function setProduct(uint256 productId, uint256 price, bool active) external onlyOwner {
        products[productId] = Product({price: price, active: active});
        emit ProductSet(productId, price, active);
    }

    function setShopWallet(address newShopWallet) external onlyOwner {
        require(newShopWallet != address(0), "shop zero");
        shopWallet = newShopWallet;
        emit ShopWalletSet(newShopWallet);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "owner zero");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }
}
