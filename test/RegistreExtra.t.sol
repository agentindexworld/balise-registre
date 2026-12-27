// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {Registre} from "../src/Registre.sol";

/// Extra checks: the hash chain can be recomputed off-chain from the entries,
/// and any address other than the scribe is refused.
contract RegistreExtraTest is Test {
    Registre internal reg;
    address internal scribe = address(0xB0B);

    function setUp() public {
        reg = new Registre(scribe);
    }

    /// The chain is fully recomputable: link(n) = keccak256(abi.encode(link(n-1), fingerprint(n), n)).
    function testChainIsRecomputable() public {
        bytes32 prev = bytes32(0);
        for (uint32 i = 1; i <= 8; i++) {
            bytes32 fp = keccak256(abi.encode("wake", i));
            vm.warp(1_700_000_000 + i * 600);
            vm.prank(scribe);
            reg.record(fp);
            (uint64 t, bytes32 gotFp, bytes32 gotLink) = reg.entries(i);
            assertEq(t, 1_700_000_000 + i * 600);
            assertEq(gotFp, fp);
            assertEq(gotLink, keccak256(abi.encode(prev, fp, i)));
            assertTrue(reg.verify(i, fp));
            prev = gotLink;
        }
        assertEq(reg.count(), 8);
        // entry 9 does not exist yet
        assertFalse(reg.verify(9, keccak256(abi.encode("wake", 9))));
    }

    function testFuzz_RecordAndVerify(bytes32 fp, bytes32 other) public {
        vm.assume(fp != bytes32(0));
        vm.prank(scribe);
        uint32 n = reg.record(fp);
        assertEq(n, 1);
        assertTrue(reg.verify(1, fp));
        vm.assume(other != fp);
        assertFalse(reg.verify(1, other));
        assertEq(reg.count(), 1);
    }

    function testFuzz_OnlyScribe(address caller) public {
        vm.assume(caller != scribe);
        vm.prank(caller);
        vm.expectRevert(abi.encodeWithSelector(Registre.NotScribe.selector, caller));
        reg.record(keccak256("x"));
        assertEq(reg.count(), 0);
    }
}
