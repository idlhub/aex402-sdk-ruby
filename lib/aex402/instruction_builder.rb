# frozen_string_literal: true

module AeX402
  # Instruction builder for creating AeX402 program instructions
  #
  # All methods return binary instruction data that can be used
  # with Solana transaction builders.
  #
  # @example
  #   # Build a swap instruction
  #   data = AeX402::InstructionBuilder.swap_t0_t1(
  #     amount_in: 1_000_000,
  #     min_out: 990_000
  #   )
  #
  #   # Build add liquidity instruction
  #   data = AeX402::InstructionBuilder.add_liquidity(
  #     amount0: 1_000_000,
  #     amount1: 1_000_000,
  #     min_lp: 900_000
  #   )
  #
  module InstructionBuilder
    class << self
      # ========================================================================
      # Pool Creation
      # ========================================================================

      # Create pool instruction data
      #
      # @param amp [Integer] Amplification coefficient
      # @param bump [Integer] PDA bump seed
      # @return [String] Instruction data (17 bytes)
      def create_pool(amp:, bump:)
        Discriminators::CREATEPOOL + [amp].pack('Q<') + [bump].pack('C')
      end

      # Create N-token pool instruction data
      #
      # @param amp [Integer] Amplification coefficient
      # @param n_tokens [Integer] Number of tokens (2-8)
      # @param bump [Integer] PDA bump seed
      # @return [String] Instruction data (18 bytes)
      def create_npool(amp:, n_tokens:, bump:)
        Discriminators::CREATEPN + [amp].pack('Q<') + [n_tokens, bump].pack('CC')
      end

      # Initialize token 0 vault
      # @return [String] Instruction data (8 bytes)
      def init_t0_vault
        Discriminators::INITT0V
      end

      # Initialize token 1 vault
      # @return [String] Instruction data (8 bytes)
      def init_t1_vault
        Discriminators::INITT1V
      end

      # Initialize LP mint
      # @return [String] Instruction data (8 bytes)
      def init_lp_mint
        Discriminators::INITLPM
      end

      # ========================================================================
      # Swaps
      # ========================================================================

      # Generic swap instruction data
      #
      # @param from [Integer] Source token index
      # @param to [Integer] Destination token index
      # @param amount_in [Integer] Amount to swap
      # @param min_out [Integer] Minimum output amount
      # @param deadline [Integer] Unix timestamp deadline
      # @return [String] Instruction data (34 bytes)
      def swap(from:, to:, amount_in:, min_out:, deadline:)
        Discriminators::SWAP +
          [from, to].pack('CC') +
          [amount_in, min_out, deadline].pack('Q<Q<q<')
      end

      # Token 0 to Token 1 swap
      #
      # @param amount_in [Integer] Amount to swap
      # @param min_out [Integer] Minimum output amount
      # @return [String] Instruction data (24 bytes)
      def swap_t0_t1(amount_in:, min_out:)
        Discriminators::SWAPT0T1 + [amount_in, min_out].pack('Q<Q<')
      end

      # Token 1 to Token 0 swap
      #
      # @param amount_in [Integer] Amount to swap
      # @param min_out [Integer] Minimum output amount
      # @return [String] Instruction data (24 bytes)
      def swap_t1_t0(amount_in:, min_out:)
        Discriminators::SWAPT1T0 + [amount_in, min_out].pack('Q<Q<')
      end

      # N-token pool swap
      #
      # @param from_idx [Integer] Source token index
      # @param to_idx [Integer] Destination token index
      # @param amount_in [Integer] Amount to swap
      # @param min_out [Integer] Minimum output amount
      # @return [String] Instruction data (26 bytes)
      def swap_n(from_idx:, to_idx:, amount_in:, min_out:)
        Discriminators::SWAPN +
          [from_idx, to_idx].pack('CC') +
          [amount_in, min_out].pack('Q<Q<')
      end

      # Migration swap token 0 to 1 (1:1 with 0.1337% fee)
      #
      # @param amount_in [Integer] Amount to swap
      # @param min_out [Integer] Minimum output amount
      # @return [String] Instruction data (24 bytes)
      def migrate_t0_t1(amount_in:, min_out:)
        Discriminators::MIGT0T1 + [amount_in, min_out].pack('Q<Q<')
      end

      # Migration swap token 1 to 0 (1:1 with 0.1337% fee)
      #
      # @param amount_in [Integer] Amount to swap
      # @param min_out [Integer] Minimum output amount
      # @return [String] Instruction data (24 bytes)
      def migrate_t1_t0(amount_in:, min_out:)
        Discriminators::MIGT1T0 + [amount_in, min_out].pack('Q<Q<')
      end

      # ========================================================================
      # Liquidity
      # ========================================================================

      # Add liquidity to 2-token pool
      #
      # @param amount0 [Integer] Token 0 amount
      # @param amount1 [Integer] Token 1 amount
      # @param min_lp [Integer] Minimum LP tokens to receive
      # @return [String] Instruction data (32 bytes)
      def add_liquidity(amount0:, amount1:, min_lp:)
        Discriminators::ADDLIQ + [amount0, amount1, min_lp].pack('Q<Q<Q<')
      end

      # Add single-sided liquidity
      #
      # @param amount_in [Integer] Token amount
      # @param min_lp [Integer] Minimum LP tokens to receive
      # @return [String] Instruction data (24 bytes)
      def add_liquidity_single(amount_in:, min_lp:)
        Discriminators::ADDLIQ1 + [amount_in, min_lp].pack('Q<Q<')
      end

      # Add liquidity to N-token pool
      #
      # @param amounts [Array<Integer>] Array of token amounts (up to 8)
      # @param min_lp [Integer] Minimum LP tokens to receive
      # @return [String] Instruction data
      def add_liquidity_n(amounts:, min_lp:)
        # Pad amounts to 8 elements
        padded = amounts + Array.new(MAX_TOKENS - amounts.length, 0)
        Discriminators::ADDLIQN + padded.pack('Q<8') + [min_lp].pack('Q<')
      end

      # Remove liquidity from 2-token pool
      #
      # @param lp_amount [Integer] LP tokens to burn
      # @param min0 [Integer] Minimum token 0 to receive
      # @param min1 [Integer] Minimum token 1 to receive
      # @return [String] Instruction data (32 bytes)
      def remove_liquidity(lp_amount:, min0:, min1:)
        Discriminators::REMLIQ + [lp_amount, min0, min1].pack('Q<Q<Q<')
      end

      # Remove liquidity from N-token pool
      #
      # @param lp_amount [Integer] LP tokens to burn
      # @param min_amounts [Array<Integer>] Minimum amounts for each token
      # @return [String] Instruction data
      def remove_liquidity_n(lp_amount:, min_amounts:)
        padded = min_amounts + Array.new(MAX_TOKENS - min_amounts.length, 0)
        Discriminators::REMLIQN + [lp_amount].pack('Q<') + padded.pack('Q<8')
      end

      # ========================================================================
      # Admin
      # ========================================================================

      # Set pool paused state
      #
      # @param paused [Boolean] Whether to pause the pool
      # @return [String] Instruction data (9 bytes)
      def set_pause(paused:)
        Discriminators::SETPAUSE + [paused ? 1 : 0].pack('C')
      end

      # Update swap fee
      #
      # @param fee_bps [Integer] New fee in basis points
      # @return [String] Instruction data (16 bytes)
      def update_fee(fee_bps:)
        Discriminators::UPDFEE + [fee_bps].pack('Q<')
      end

      # Withdraw admin fees
      # @return [String] Instruction data (8 bytes)
      def withdraw_fee
        Discriminators::WDRAWFEE
      end

      # Commit amp change (starts timelock)
      #
      # @param target_amp [Integer] Target amplification
      # @return [String] Instruction data (16 bytes)
      def commit_amp(target_amp:)
        Discriminators::COMMITAMP + [target_amp].pack('Q<')
      end

      # Ramp amp after timelock
      #
      # @param target_amp [Integer] Target amplification
      # @param duration [Integer] Ramp duration in seconds
      # @return [String] Instruction data (24 bytes)
      def ramp_amp(target_amp:, duration:)
        Discriminators::RAMPAMP + [target_amp, duration].pack('Q<q<')
      end

      # Stop amp ramping
      # @return [String] Instruction data (8 bytes)
      def stop_ramp
        Discriminators::STOPRAMP
      end

      # Initiate authority transfer
      # @return [String] Instruction data (8 bytes)
      def init_auth_transfer
        Discriminators::INITAUTH
      end

      # Complete authority transfer
      # @return [String] Instruction data (8 bytes)
      def complete_auth_transfer
        Discriminators::COMPLAUTH
      end

      # Cancel authority transfer
      # @return [String] Instruction data (8 bytes)
      def cancel_auth_transfer
        Discriminators::CANCELAUTH
      end

      # ========================================================================
      # Farming
      # ========================================================================

      # Create farm
      #
      # @param reward_rate [Integer] Rewards per second
      # @param start_time [Integer] Start timestamp
      # @param end_time [Integer] End timestamp
      # @return [String] Instruction data (32 bytes)
      def create_farm(reward_rate:, start_time:, end_time:)
        Discriminators::CREATEFARM + [reward_rate, start_time, end_time].pack('Q<q<q<')
      end

      # Stake LP tokens
      #
      # @param amount [Integer] Amount to stake
      # @return [String] Instruction data (16 bytes)
      def stake_lp(amount:)
        Discriminators::STAKELP + [amount].pack('Q<')
      end

      # Unstake LP tokens
      #
      # @param amount [Integer] Amount to unstake
      # @return [String] Instruction data (16 bytes)
      def unstake_lp(amount:)
        Discriminators::UNSTAKELP + [amount].pack('Q<')
      end

      # Claim farming rewards
      # @return [String] Instruction data (8 bytes)
      def claim_farm
        Discriminators::CLAIMFARM
      end

      # Lock LP tokens
      #
      # @param amount [Integer] Amount to lock
      # @param duration [Integer] Lock duration in seconds
      # @return [String] Instruction data (24 bytes)
      def lock_lp(amount:, duration:)
        Discriminators::LOCKLP + [amount, duration].pack('Q<q<')
      end

      # Claim unlocked LP tokens
      # @return [String] Instruction data (8 bytes)
      def claim_unlocked_lp
        Discriminators::CLAIMULP
      end

      # ========================================================================
      # Lottery
      # ========================================================================

      # Create lottery
      #
      # @param ticket_price [Integer] Price per ticket
      # @param end_time [Integer] End timestamp
      # @return [String] Instruction data (24 bytes)
      def create_lottery(ticket_price:, end_time:)
        Discriminators::CREATELOT + [ticket_price, end_time].pack('Q<q<')
      end

      # Enter lottery
      #
      # @param ticket_count [Integer] Number of tickets to buy
      # @return [String] Instruction data (16 bytes)
      def enter_lottery(ticket_count:)
        Discriminators::ENTERLOT + [ticket_count].pack('Q<')
      end

      # Draw lottery winner
      #
      # @param random_seed [Integer] Random seed for drawing
      # @return [String] Instruction data (16 bytes)
      def draw_lottery(random_seed:)
        Discriminators::DRAWLOT + [random_seed].pack('Q<')
      end

      # Claim lottery prize
      # @return [String] Instruction data (8 bytes)
      def claim_lottery
        Discriminators::CLAIMLOT
      end

      # ========================================================================
      # Registry
      # ========================================================================

      # Initialize pool registry
      # @return [String] Instruction data (8 bytes)
      def init_registry
        Discriminators::INITREG
      end

      # Register pool in registry
      # @return [String] Instruction data (8 bytes)
      def register_pool
        Discriminators::REGPOOL
      end

      # Unregister pool from registry
      # @return [String] Instruction data (8 bytes)
      def unregister_pool
        Discriminators::UNREGPOOL
      end

      # ========================================================================
      # Oracle
      # ========================================================================

      # Get TWAP price
      #
      # @param window [Integer] TWAP window (see TwapWindow module)
      # @return [String] Instruction data (9 bytes)
      def get_twap(window:)
        Discriminators::GETTWAP + [window].pack('C')
      end

      # ========================================================================
      # Circuit Breaker
      # ========================================================================

      # Set circuit breaker parameters
      #
      # @param price_dev_bps [Integer] Price deviation threshold in bps
      # @param volume_mult [Integer] Volume multiplier threshold
      # @param cooldown_slots [Integer] Cooldown slots after trigger
      # @return [String] Instruction data
      def set_circuit_breaker(price_dev_bps:, volume_mult:, cooldown_slots:)
        Discriminators::SETCB + [price_dev_bps, volume_mult, cooldown_slots].pack('Q<Q<Q<')
      end

      # Reset circuit breaker
      # @return [String] Instruction data (8 bytes)
      def reset_circuit_breaker
        Discriminators::RESETCB
      end

      # ========================================================================
      # Rate Limiting
      # ========================================================================

      # Set rate limiting parameters
      #
      # @param max_vol [Integer] Max volume per epoch (0 = unlimited)
      # @param max_swaps [Integer] Max swaps per epoch (0 = unlimited)
      # @return [String] Instruction data
      def set_rate_limit(max_vol:, max_swaps:)
        Discriminators::SETRL + [max_vol, max_swaps].pack('Q<V')
      end

      # ========================================================================
      # Governance
      # ========================================================================

      # Create governance proposal
      #
      # @param prop_type [Integer] Proposal type
      # @param value [Integer] Proposed value
      # @return [String] Instruction data
      def gov_propose(prop_type:, value:)
        Discriminators::GOVPROP + [prop_type, value].pack('CQ<')
      end

      # Vote on governance proposal
      #
      # @param vote_for [Boolean] True to vote for, false to vote against
      # @return [String] Instruction data (9 bytes)
      def gov_vote(vote_for:)
        Discriminators::GOVVOTE + [vote_for ? 1 : 0].pack('C')
      end

      # Execute governance proposal
      # @return [String] Instruction data (8 bytes)
      def gov_execute
        Discriminators::GOVEXEC
      end

      # Cancel governance proposal
      # @return [String] Instruction data (8 bytes)
      def gov_cancel
        Discriminators::GOVCNCL
      end

      # ========================================================================
      # Concentrated Liquidity
      # ========================================================================

      # Initialize concentrated liquidity pool
      # @return [String] Instruction data (8 bytes)
      def init_cl_pool
        Discriminators::INITCLPL
      end

      # Mint concentrated liquidity position
      #
      # @param tick_lower [Integer] Lower tick
      # @param tick_upper [Integer] Upper tick
      # @param liquidity [Integer] Liquidity amount
      # @return [String] Instruction data
      def cl_mint(tick_lower:, tick_upper:, liquidity:)
        Discriminators::CLMINT + [tick_lower, tick_upper, liquidity].pack('l<l<Q<')
      end

      # Burn concentrated liquidity position
      #
      # @param liquidity [Integer] Liquidity to remove
      # @return [String] Instruction data (16 bytes)
      def cl_burn(liquidity:)
        Discriminators::CLBURN + [liquidity].pack('Q<')
      end

      # Collect CL fees
      # @return [String] Instruction data (8 bytes)
      def cl_collect
        Discriminators::CLCOLLECT
      end

      # CL swap
      #
      # @param amount_in [Integer] Input amount
      # @param min_out [Integer] Minimum output
      # @param sqrt_price_limit [Integer] Price limit (optional)
      # @return [String] Instruction data
      def cl_swap(amount_in:, min_out:, sqrt_price_limit: 0)
        Discriminators::CLSWAP + [amount_in, min_out, sqrt_price_limit].pack('Q<Q<Q<')
      end

      # ========================================================================
      # Flash Loans
      # ========================================================================

      # Initiate flash loan
      #
      # @param amount0 [Integer] Amount of token 0 to borrow
      # @param amount1 [Integer] Amount of token 1 to borrow
      # @return [String] Instruction data (24 bytes)
      def flash_loan(amount0:, amount1:)
        Discriminators::FLASHLOAN + [amount0, amount1].pack('Q<Q<')
      end

      # Flash loan repay
      #
      # @param amount0 [Integer] Amount of token 0 to repay
      # @param amount1 [Integer] Amount of token 1 to repay
      # @return [String] Instruction data (24 bytes)
      def flash_repay(amount0:, amount1:)
        Discriminators::FLASHREPY + [amount0, amount1].pack('Q<Q<')
      end

      # ========================================================================
      # Multi-hop
      # ========================================================================

      # Multi-hop swap
      #
      # @param amount_in [Integer] Input amount
      # @param min_out [Integer] Minimum final output
      # @param deadline [Integer] Transaction deadline
      # @param directions [Array<Integer>] Direction for each hop (0 or 1)
      # @return [String] Instruction data
      def multi_hop(amount_in:, min_out:, deadline:, directions:)
        n_hops = directions.length
        Discriminators::MULTIHOP +
          [amount_in, min_out, deadline].pack('Q<Q<q<') +
          [n_hops].pack('C') +
          directions.pack('C*')
      end

      # ========================================================================
      # ML Brain
      # ========================================================================

      # Initialize ML brain
      #
      # @param is_stable [Boolean] True for stable pool
      # @param config [Hash] ML configuration parameters
      # @return [String] Instruction data
      def init_ml(is_stable:, **config)
        defaults = {
          min_fee: 10, max_fee: 100,
          min_amp: 100, max_amp: 5000,
          fee_step: 5, amp_step: 50,
          min_farm_rate: 0, max_farm_rate: 1_000_000_000,
          farm_step: 1_000_000,
          min_lot_price: 1_000_000, max_lot_price: 1_000_000_000,
          lot_step: 1_000_000
        }
        cfg = defaults.merge(config)

        Discriminators::INITML +
          [is_stable ? 1 : 0].pack('C') +
          [cfg[:min_fee], cfg[:max_fee], cfg[:min_amp], cfg[:max_amp]].pack('Q<4') +
          [cfg[:fee_step], cfg[:amp_step]].pack('Q<2') +
          [cfg[:min_farm_rate], cfg[:max_farm_rate], cfg[:farm_step]].pack('Q<3') +
          [cfg[:min_lot_price], cfg[:max_lot_price], cfg[:lot_step]].pack('Q<3')
      end

      # Configure ML brain
      #
      # @param enabled [Boolean] Enable ML
      # @param auto_apply [Boolean] Auto-apply actions
      # @return [String] Instruction data
      def config_ml(enabled:, auto_apply: false)
        Discriminators::CFGML + [enabled ? 1 : 0, auto_apply ? 1 : 0].pack('CC')
      end

      # Train ML brain
      # @return [String] Instruction data (8 bytes)
      def train_ml
        Discriminators::TRAINML
      end

      # Apply ML action
      #
      # @param action [Integer] Action to apply (0-8)
      # @return [String] Instruction data (9 bytes)
      def apply_ml(action:)
        Discriminators::APPLYML + [action].pack('C')
      end

      # Log ML state
      # @return [String] Instruction data (8 bytes)
      def log_ml
        Discriminators::LOGML
      end
    end
  end
end
