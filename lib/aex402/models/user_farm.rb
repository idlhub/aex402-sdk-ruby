# frozen_string_literal: true

module AeX402
  module Models
    # UserFarm - matches C struct in aex402.c
    # Size: 96 bytes
    #
    # @example
    #   user_farm = UserFarm.from_bytes(binary_data)
    #   puts user_farm.staked
    #   puts user_farm.locked?
    #
    class UserFarm
      BYTE_SIZE = 96

      attr_accessor :discriminator
      attr_accessor :owner
      attr_accessor :farm
      attr_accessor :staked
      attr_accessor :reward_debt
      attr_accessor :lock_end

      def initialize
        @discriminator = AeX402::AccountDiscriminators::UFARM
        @owner = nil
        @farm = nil
        @staked = 0
        @reward_debt = 0
        @lock_end = 0
      end

      # Check if tokens are locked
      def locked?(now = Time.now.to_i)
        @lock_end > now
      end

      # Get remaining lock time in seconds
      def lock_remaining(now = Time.now.to_i)
        remaining = @lock_end - now
        [remaining, 0].max
      end

      # Parse UserFarm from binary data
      #
      # @param data [String] Binary data (96+ bytes)
      # @return [UserFarm, nil] UserFarm or nil if invalid
      def self.from_bytes(data)
        return nil if data.nil? || data.bytesize < BYTE_SIZE

        # Check discriminator
        disc = data[0, 8]
        return nil unless disc == AeX402::AccountDiscriminators::UFARM

        user_farm = new
        user_farm.discriminator = disc
        offset = 8

        # Owner pubkey (32 bytes)
        user_farm.owner = data[offset, 32]
        offset += 32

        # Farm pubkey (32 bytes)
        user_farm.farm = data[offset, 32]
        offset += 32

        # Core fields (3 * 8 = 24 bytes)
        user_farm.staked, user_farm.reward_debt, lock_end =
          data[offset, 24].unpack('Q<Q<q<')
        user_farm.lock_end = lock_end

        user_farm
      end

      def to_h
        {
          discriminator: @discriminator,
          owner: Pool.pubkey_to_base58(@owner),
          farm: Pool.pubkey_to_base58(@farm),
          staked: @staked,
          reward_debt: @reward_debt,
          lock_end: @lock_end
        }
      end
    end
  end
end
