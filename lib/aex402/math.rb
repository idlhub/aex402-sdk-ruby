# frozen_string_literal: true

module AeX402
  # StableSwap math for off-chain simulation
  # All calculations use Ruby's native BigInteger (Integer class)
  #
  # @example
  #   # Calculate invariant D
  #   d = AeX402::Math.calc_d(1_000_000_000, 1_000_000_000, 100)
  #
  #   # Simulate a swap
  #   output = AeX402::Math.simulate_swap(
  #     bal_in: 1_000_000_000,
  #     bal_out: 1_000_000_000,
  #     amount_in: 1_000_000,
  #     amp: 100,
  #     fee_bps: 30
  #   )
  #
  module Math
    FEE_DENOMINATOR = 10_000

    class << self
      # Calculate invariant D for 2-token pool
      # Uses Newton's method iteration (max 255 iterations)
      #
      # @param x [Integer] Balance of token 0
      # @param y [Integer] Balance of token 1
      # @param amp [Integer] Amplification coefficient
      # @return [Integer, nil] Invariant D or nil if failed to converge
      def calc_d(x, y, amp)
        # Guard against division by zero
        return 0 if x.zero? || y.zero?

        s = x + y
        return 0 if s.zero?

        d = s
        ann = amp * 4 # A * n^n where n=2

        # Guard against zero amp
        return nil if ann.zero?

        AeX402::NEWTON_ITERATIONS.times do
          # d_p = d^3 / (4 * x * y)
          d_p = d * d / (x * 2)
          d_p = d_p * d / (y * 2)

          d_prev = d

          # d = (ann * s + d_p * 2) * d / ((ann - 1) * d + 3 * d_p)
          num = (ann * s + d_p * 2) * d
          denom = (ann - 1) * d + d_p * 3
          return nil if denom.zero?
          d = num / denom

          # Check convergence
          diff = d > d_prev ? d - d_prev : d_prev - d
          return d if diff <= 1
        end

        nil # Failed to converge
      end

      # Calculate output amount y given input x for swap
      # Uses Newton's method iteration
      #
      # @param x_new [Integer] New balance of input token after adding input
      # @param d [Integer] Pool invariant D
      # @param amp [Integer] Amplification coefficient
      # @return [Integer, nil] New balance of output token or nil if failed
      def calc_y(x_new, d, amp)
        # Guard against division by zero
        return nil if x_new.zero?

        ann = amp * 4

        # Guard against zero amp
        return nil if ann.zero?

        # c = d^3 / (4 * x_new * ann)
        c = d * d / (x_new * 2)
        c = c * d / (ann * 2)

        # b = x_new + d / ann
        b = x_new + d / ann

        y = d

        AeX402::NEWTON_ITERATIONS.times do
          y_prev = y

          # y = (y^2 + c) / (2y + b - d)
          num = y * y + c
          denom = y * 2 + b - d
          return nil if denom.zero?
          y = num / denom

          # Check convergence
          diff = y > y_prev ? y - y_prev : y_prev - y
          return y if diff <= 1
        end

        nil
      end

      # Simulate a swap and return output amount
      #
      # @param bal_in [Integer] Balance of input token
      # @param bal_out [Integer] Balance of output token
      # @param amount_in [Integer] Amount to swap
      # @param amp [Integer] Amplification coefficient
      # @param fee_bps [Integer] Fee in basis points
      # @return [Integer, nil] Output amount after fees or nil if failed
      def simulate_swap(bal_in:, bal_out:, amount_in:, amp:, fee_bps:)
        d = calc_d(bal_in, bal_out, amp)
        return nil unless d

        new_bal_in = bal_in + amount_in
        new_bal_out = calc_y(new_bal_in, d, amp)
        return nil unless new_bal_out

        amount_out = bal_out - new_bal_out

        # Apply fee
        fee = amount_out * fee_bps / FEE_DENOMINATOR
        amount_out - fee
      end

      # Calculate LP tokens for deposit (2-token pool)
      #
      # @param amt0 [Integer] Token 0 deposit amount
      # @param amt1 [Integer] Token 1 deposit amount
      # @param bal0 [Integer] Current token 0 balance
      # @param bal1 [Integer] Current token 1 balance
      # @param lp_supply [Integer] Current LP token supply
      # @param amp [Integer] Amplification coefficient
      # @return [Integer, nil] LP tokens to mint or nil if failed
      def calc_lp_tokens(amt0:, amt1:, bal0:, bal1:, lp_supply:, amp:)
        if lp_supply.zero?
          # Initial deposit: LP = sqrt(amt0 * amt1)
          return isqrt(amt0 * amt1)
        end

        d0 = calc_d(bal0, bal1, amp)
        d1 = calc_d(bal0 + amt0, bal1 + amt1, amp)

        return nil if d0.nil? || d1.nil? || d0.zero?

        # LP tokens = lp_supply * (d1 - d0) / d0
        lp_supply * (d1 - d0) / d0
      end

      # Calculate tokens received for LP burn
      #
      # @param lp_amount [Integer] LP tokens to burn
      # @param bal0 [Integer] Current token 0 balance
      # @param bal1 [Integer] Current token 1 balance
      # @param lp_supply [Integer] Current LP token supply
      # @return [Hash, nil] Hash with :amount0 and :amount1 or nil if invalid
      def calc_withdraw(lp_amount:, bal0:, bal1:, lp_supply:)
        return nil if lp_supply.zero?

        {
          amount0: bal0 * lp_amount / lp_supply,
          amount1: bal1 * lp_amount / lp_supply
        }
      end

      # Calculate current amp during ramping
      #
      # @param amp [Integer] Initial amp
      # @param target_amp [Integer] Target amp
      # @param ramp_start [Integer] Ramp start timestamp
      # @param ramp_end [Integer] Ramp end timestamp
      # @param now [Integer] Current timestamp
      # @return [Integer] Current effective amp
      def get_current_amp(amp:, target_amp:, ramp_start:, ramp_end:, now: Time.now.to_i)
        return target_amp if now >= ramp_end || ramp_end == ramp_start
        return amp if now <= ramp_start

        elapsed = now - ramp_start
        duration = ramp_end - ramp_start

        if target_amp > amp
          diff = target_amp - amp
          amp + (diff * elapsed / duration)
        else
          diff = amp - target_amp
          amp - (diff * elapsed / duration)
        end
      end

      # Calculate price impact for a swap
      #
      # @param bal_in [Integer] Balance of input token
      # @param bal_out [Integer] Balance of output token
      # @param amount_in [Integer] Amount to swap
      # @param amp [Integer] Amplification coefficient
      # @param fee_bps [Integer] Fee in basis points
      # @return [Float, nil] Price impact as decimal (0.01 = 1%) or nil if failed
      def calc_price_impact(bal_in:, bal_out:, amount_in:, amp:, fee_bps:)
        amount_out = simulate_swap(
          bal_in: bal_in,
          bal_out: bal_out,
          amount_in: amount_in,
          amp: amp,
          fee_bps: fee_bps
        )
        return nil unless amount_out

        # Price impact = 1 - (amount_out / amount_in)
        ratio = amount_out.to_f / amount_in
        1.0 - ratio
      end

      # Calculate minimum output with slippage
      #
      # @param expected_output [Integer] Expected output amount
      # @param slippage_bps [Integer] Slippage tolerance in basis points
      # @return [Integer] Minimum acceptable output
      def calc_min_output(expected_output, slippage_bps)
        expected_output * (FEE_DENOMINATOR - slippage_bps) / FEE_DENOMINATOR
      end

      # Calculate virtual price (LP value relative to underlying)
      #
      # @param bal0 [Integer] Token 0 balance
      # @param bal1 [Integer] Token 1 balance
      # @param lp_supply [Integer] LP token supply
      # @param amp [Integer] Amplification coefficient
      # @return [Integer, nil] Virtual price scaled by 1e18 or nil if failed
      def calc_virtual_price(bal0:, bal1:, lp_supply:, amp:)
        return nil if lp_supply.zero?

        d = calc_d(bal0, bal1, amp)
        return nil unless d

        # Virtual price = D * 1e18 / lpSupply
        precision = 10**18
        d * precision / lp_supply
      end

      # Check if swap would cause excessive imbalance
      #
      # @param bal0 [Integer] Token 0 balance
      # @param bal1 [Integer] Token 1 balance
      # @param max_imbalance_ratio [Float] Maximum allowed ratio
      # @return [Boolean] True if imbalance is acceptable
      def check_imbalance(bal0, bal1, max_imbalance_ratio: 10.0)
        return false if bal0.zero? || bal1.zero?

        ratio = bal0 > bal1 ? bal0.to_f / bal1 : bal1.to_f / bal0
        ratio <= max_imbalance_ratio
      end

      # ========================================================================
      # N-Token Pool Math
      # ========================================================================

      # Calculate invariant D for N-token pool
      #
      # @param balances [Array<Integer>] Token balances
      # @param amp [Integer] Amplification coefficient
      # @return [Integer, nil] Invariant D or nil if failed to converge
      def calc_d_n(balances, amp)
        n = balances.length
        s = balances.sum
        return 0 if s.zero?

        d = s
        ann = amp * (n**n) # A * n^n

        AeX402::NEWTON_ITERATIONS.times do
          # d_p = d^(n+1) / (n^n * prod(balances))
          d_p = d
          balances.each do |b|
            d_p = d_p * d / (b * n)
          end

          d_prev = d

          # d = (ann * s + d_p * n) * d / ((ann - 1) * d + (n + 1) * d_p)
          num = (ann * s + d_p * n) * d
          denom = (ann - 1) * d + (n + 1) * d_p
          d = num / denom

          # Check convergence
          diff = d > d_prev ? d - d_prev : d_prev - d
          return d if diff <= 1
        end

        nil
      end

      # Calculate output for N-token swap
      #
      # @param balances [Array<Integer>] Current balances
      # @param i [Integer] Index of token being added
      # @param j [Integer] Index of token being removed
      # @param dx [Integer] Amount of token i being added
      # @param amp [Integer] Amplification coefficient
      # @return [Integer, nil] Amount of token j received or nil if failed
      def calc_y_n(balances:, i:, j:, dx:, amp:)
        n = balances.length
        return nil if i >= n || j >= n || i == j

        # Create new balances with dx added to position i
        new_balances = balances.dup
        new_balances[i] += dx

        # Calculate new D
        d = calc_d_n(balances, amp)
        return nil unless d

        ann = amp * (n**n)

        # Calculate sum excluding j
        s_ = 0
        c = d
        n.times do |k|
          next if k == j

          x = k == i ? new_balances[k] : balances[k]
          s_ += x
          c = c * d / (x * n)
        end
        c = c * d / (ann * n)

        b = s_ + d / ann

        # Newton's method to find y
        y = d
        AeX402::NEWTON_ITERATIONS.times do
          y_prev = y
          y = (y * y + c) / (2 * y + b - d)

          diff = y > y_prev ? y - y_prev : y_prev - y
          return balances[j] - y if diff <= 1
        end

        nil
      end

      # Simulate N-token swap
      #
      # @param balances [Array<Integer>] Current balances
      # @param from_idx [Integer] Index of input token
      # @param to_idx [Integer] Index of output token
      # @param amount_in [Integer] Amount to swap
      # @param amp [Integer] Amplification coefficient
      # @param fee_bps [Integer] Fee in basis points
      # @return [Integer, nil] Output amount or nil if failed
      def simulate_swap_n(balances:, from_idx:, to_idx:, amount_in:, amp:, fee_bps:)
        amount_out = calc_y_n(
          balances: balances,
          i: from_idx,
          j: to_idx,
          dx: amount_in,
          amp: amp
        )
        return nil unless amount_out

        # Apply fee
        fee = amount_out * fee_bps / FEE_DENOMINATOR
        amount_out - fee
      end

      private

      # Integer square root using Newton's method
      #
      # @param n [Integer] Number to take square root of
      # @return [Integer] Floor of square root
      def isqrt(n)
        return 0 if n.zero?
        return 1 if n < 4

        x = n
        y = (x + 1) / 2

        while y < x
          x = y
          y = (x + n / x) / 2
        end

        x
      end
    end
  end
end
