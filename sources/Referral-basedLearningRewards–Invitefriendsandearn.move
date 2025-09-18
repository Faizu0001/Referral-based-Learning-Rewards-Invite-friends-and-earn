module MyModule::ReferralLearningRewards {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;

    /// Struct representing a user's referral and learning data
    struct UserProfile has store, key { 
        referrals_made: u64,        // Number of friends referred
        learning_completed: u64,    // Number of learning modules completed
        total_rewards: u64,         // Total rewards earned
        referrer: address,          // Address of the person who referred this user
    }

    /// Reward rates (in tokens)
    const REFERRAL_REWARD: u64 = 100;
    const LEARNING_REWARD: u64 = 50;

    /// Error codes
    const E_USER_ALREADY_EXISTS: u64 = 1;
    const E_USER_NOT_EXISTS: u64 = 2;
    const E_CANNOT_REFER_SELF: u64 = 3;

    /// Function to register a new user with optional referrer
    public fun register_user(user: &signer, referrer_addr: address) acquires UserProfile {
        let user_addr = signer::address_of(user);
        
        // Check if user already exists
        assert!(!exists<UserProfile>(user_addr), E_USER_ALREADY_EXISTS);
        
        // Cannot refer yourself
        assert!(user_addr != referrer_addr, E_CANNOT_REFER_SELF);

        // Create new user profile
        let profile = UserProfile {
            referrals_made: 0,
            learning_completed: 0,
            total_rewards: 0,
            referrer: referrer_addr,
        };

        move_to(user, profile);

        // If there's a valid referrer, update their referral count and reward them
        if (exists<UserProfile>(referrer_addr)) {
            let referrer_profile = borrow_global_mut<UserProfile>(referrer_addr);
            referrer_profile.referrals_made = referrer_profile.referrals_made + 1;
            referrer_profile.total_rewards = referrer_profile.total_rewards + REFERRAL_REWARD;
            
            // Mint and deposit referral reward to referrer
            let reward = coin::withdraw<AptosCoin>(user, REFERRAL_REWARD);
            coin::deposit<AptosCoin>(referrer_addr, reward);
        };
    }

    /// Function to complete learning modules and earn rewards
    public fun complete_learning(user: &signer, modules_completed: u64) acquires UserProfile {
        let user_addr = signer::address_of(user);
        
        // Check if user exists
        assert!(exists<UserProfile>(user_addr), E_USER_NOT_EXISTS);

        let profile = borrow_global_mut<UserProfile>(user_addr);
        
        // Update learning progress
        profile.learning_completed = profile.learning_completed + modules_completed;
        
        // Calculate and add learning rewards
        let learning_reward = modules_completed * LEARNING_REWARD;
        profile.total_rewards = profile.total_rewards + learning_reward;
        
        // Mint and deposit learning reward to user
        let reward = coin::withdraw<AptosCoin>(user, learning_reward);
        coin::deposit<AptosCoin>(user_addr, reward);
    }
}