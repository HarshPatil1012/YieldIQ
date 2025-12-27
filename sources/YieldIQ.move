module MyModule::YieldVault {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use aptos_framework::timestamp;

    /// Struct representing a yield optimization vault.
    struct Vault has store, key {
        total_deposited: u64,      // Total tokens deposited in the vault
        total_shares: u64,          // Total shares issued to depositors
        last_compound_time: u64,    // Timestamp of last auto-compound
        yield_earned: u64,          // Total yield earned from strategies
    }

    /// Struct representing a user's position in the vault.
    struct UserPosition has store, key {
        shares: u64,                // User's share of the vault
        deposited_amount: u64,      // Original amount deposited
    }

    /// Function to initialize a new yield vault.
    public fun create_vault(owner: &signer) {
        let vault = Vault {
            total_deposited: 0,
            total_shares: 0,
            last_compound_time: timestamp::now_seconds(),
            yield_earned: 0,
        };
        move_to(owner, vault);
    }

    /// Function to deposit tokens into the vault and receive shares.
    public fun deposit(user: &signer, vault_owner: address, amount: u64) acquires Vault {
        let vault = borrow_global_mut<Vault>(vault_owner);
        
        // Transfer tokens from user to vault owner
        let deposit_coins = coin::withdraw<AptosCoin>(user, amount);
        coin::deposit<AptosCoin>(vault_owner, deposit_coins);

        // Calculate shares based on current vault value
        let shares_to_mint = if (vault.total_shares == 0) {
            amount
        } else {
            (amount * vault.total_shares) / vault.total_deposited
        };

        vault.total_deposited = vault.total_deposited + amount;
        vault.total_shares = vault.total_shares + shares_to_mint;

        // Create user position (only first deposit)
        let user_addr = signer::address_of(user);
        if (!exists<UserPosition>(user_addr)) {
            move_to(user, UserPosition { shares: shares_to_mint, deposited_amount: amount });
        };
    }
}