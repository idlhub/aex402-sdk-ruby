# frozen_string_literal: true

module AeX402
  module Models
    # Farm - matches C struct in aex402.c
    # Size: ~120 bytes
    #
    # @example
    #   farm = Farm.from_bytes(binary_data)
    #   puts farm.reward_rate
    #   puts farm.total_staked
    #
    class Farm
      BYTE_SIZE = 120

      attr_accessor :discriminator
      attr_accessor :pool
      attr_accessor :reward_mint
      attr_accessor :reward_rate
      attr_accessor :start_time
      attr_accessor :end_time
      attr_accessor :total_staked
      attr_accessor :acc_reward
      attr_accessor :last_update

      def initialize
        @discriminator = AeX402::AccountDiscriminators::FARM
        @pool = nil
        @reward_mint = nil
        @reward_rate = 0
        @start_time = 0
        @end_time = 0
        @total_staked = 0
        @acc_reward = 0
        @last_update = 0
      end

      # Check if farming is active
      def active?(now = Time.now.to_i)
        now >= @start_time && now < @end_time
      end

      # Check if farming has ended
      def ended?(now = Time.now.to_i)
        now >= @end_time
      end

      # Check if farming hasn't started yet
      def pending?(now = Time.now.to_i)
        now < @start_time
      end

      # Calculate pending rewards for a staker
      #
      # @param staked [Integer] Amount staked by user
      # @param reward_debt [Integer] User's reward debt
      # @param now [Integer] Current timestamp (optional)
      # @return [Integer] Pending rewards
      def pending_rewards(staked, reward_debt, now = Time.now.to_i)
        return 0 if @total_staked.zero? || staked.zero?

        # Calculate time-based accumulation
        effective_time = [now, @end_time].min
        time_elapsed = [effective_time - @last_update, 0].max

        new_rewards = time_elapsed * @reward_rate
        current_acc = @acc_reward + (new_rewards * 10**12 / @total_staked)

        total_earned = (staked * current_acc) / 10**12
        [total_earned - reward_debt, 0].max
      end

      # Parse Farm from binary data
      #
      # @param data [String] Binary data (120+ bytes)
      # @return [Farm, nil] Farm or nil if invalid
      def self.from_bytes(data)
        return nil if data.nil? || data.bytesize < BYTE_SIZE

        # Check discriminator
        disc = data[0, 8]
        return nil unless disc == AeX402::AccountDiscriminators::FARM

        farm = new
        farm.discriminator = disc
        offset = 8

        # Pool pubkey (32 bytes)
        farm.pool = data[offset, 32]
        offset += 32

        # Reward mint pubkey (32 bytes)
        farm.reward_mint = data[offset, 32]
        offset += 32

        # Core fields (6 * 8 = 48 bytes)
        farm.reward_rate, start_time, end_time, farm.total_staked, farm.acc_reward, last_update =
          data[offset, 48].unpack('Q<q<q<Q<Q<q<')
        farm.start_time = start_time
        farm.end_time = end_time
        farm.last_update = last_update

        farm
      end

      def to_h
        {
          discriminator: @discriminator,
          pool: Pool.pubkey_to_base58(@pool),
          reward_mint: Pool.pubkey_to_base58(@reward_mint),
          reward_rate: @reward_rate,
          start_time: @start_time,
          end_time: @end_time,
          total_staked: @total_staked,
          acc_reward: @acc_reward,
          last_update: @last_update
        }
      end
    end
  end
end
