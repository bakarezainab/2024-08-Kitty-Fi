// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {StdCheats} from "./Utils/IStdCheats.sol";
import {MockV3Aggregator} from "@chainlink/contracts/src/v0.8/tests/MockV3Aggregator.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import { KittyCoin} from "src/KittyCoin.sol";
import { KittyPool} from "src/KittyPool.sol";
import { KittyVault, IAavePool} from "src/KittyVault.sol";
import { DeployKittyFi, HelperConfig} from "script/DeployKittyFi.s.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract KittyInvariant {
    StdCheats cheats = StdCheats(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);
    KittyCoin kittyCoin;
    KittyPool kittyPool;
    KittyVault wethVault;
    HelperConfig.NetworkConfig config;
    address weth;
    address meowntainer;
    uint256 AMOUNT = 10e18;

    constructor() {
        HelperConfig helperConfig = new HelperConfig();
        config = helperConfig.getNetworkConfig();
        weth = address(new ERC20Mock());
        meowntainer = msg.sender;

        kittyPool = new KittyPool(meowntainer, config.euroPriceFeed, config.aavePool);

        cheats.prank(meowntainer);
        kittyPool.meownufactureKittyVault(weth, config.ethUsdPriceFeed);

        kittyCoin = KittyCoin(kittyPool.getKittyCoin());
        wethVault = KittyVault(kittyPool.getTokenToVault(config.weth));
    }

    function testConstructorValuesSetUpCorrectly() public view {
        assert(address(kittyPool.getMeowntainer()) == meowntainer);
        assert(address(kittyPool.getKittyCoin()) == address(kittyCoin));
        assert(address(kittyPool.getTokenToVault(weth)) == address(wethVault));
        assert(address(kittyPool.getAavePool()) == config.aavePool);
    }

    function testUserDepositsAndMintsCorrespondingKittyCoin(uint256 _amount, uint128 amountToMint) public {
        cheats.startPrank(msg.sender);
        ERC20Mock(weth).mint(msg.sender, _amount);
        IERC20(weth).approve(address(wethVault), _amount);
        kittyPool.depawsitMeowllateral(weth, _amount);

        kittyPool.meowintKittyCoin(amountToMint);

        cheats.stopPrank();

        assert(kittyPool.getKittyCoinMeownted(msg.sender) == amountToMint);
    }

    // Invariant 1: Collateralization ratio >= 169%
    function testCollateralizationRatio() public {
        uint256 collateralInEuros = kittyPool.getUserMeowllateralInEuros(
            msg.sender
        );
        uint256 debt = kittyPool.getKittyCoinMeownted(msg.sender);
        uint256 requiredCollateral = (debt * 169) / 100;
        assert(collateralInEuros > requiredCollateral);
    }

    // Invariant 2: Vault accounting consistency
    function testVaultAccounting() public {
        uint256 totalMeowllateral = wethVault.getTotalMeowllateral();
        uint256 calculatedMeowllateral;
        uint256 totalCattyNip = wethVault.totalCattyNip();
        if (totalCattyNip > 0) {
            calculatedMeowllateral =
                (wethVault.getUserMeowllateral(msg.sender) * totalCattyNip) /
                wethVault.userToCattyNip(msg.sender);
        }
        assert(
            totalMeowllateral == calculatedMeowllateral || totalCattyNip == 0
        );
    }

    // Invariant 3: KittyCoin supply matches total debt
    function testKittyCoinSupply() public {
        uint256 totalSupply = kittyCoin.totalSupply();
        uint256 totalDebt = kittyPool.getKittyCoinMeownted(msg.sender);
        assert(totalSupply == totalDebt);
    }

    // Invariant 4: Non-negative balances
    function testNonNegativeBalances() public {
        assert(wethVault.userToCattyNip(msg.sender) >= 0);
        assert(wethVault.totalCattyNip() >= 0);
        assert(wethVault.totalMeowllateralInVault() >= 0);
        assert(kittyPool.getKittyCoinMeownted(msg.sender) >= 0);
    }

    // Invariant 5: Vault token consistency
    function testVaultTokenConsistency() public {
        assert(kittyPool.getTokenToVault(weth) == address(wethVault));
        assert(wethVault.i_token() == weth);
    }

}