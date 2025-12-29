# frozen_string_literal: true

module AeX402
  module Models
    # NPool (N-token, 2-8 tokens) - matches C struct in aex402.c
    # Size: 2048 bytes
    #
    # @example
    #   npool = NPool.from_bytes(binary_data)
    #   puts npool.n_tokens
    #   puts npool.balances
    #
    class NPool
      BYTE_SIZE = 2048

      attr_accessor :discriminator
      attr_accessor :authority
      attr_accessor :n_tokens, :paused, :bump
      attr_accessor :amp, :fee_bps, :admin_fee_pct, :lp_supply
      attr_accessor :mints       # Array of 8 mint pubkeys
      attr_accessor :vaults      # Array of 8 vault pubkeys
      attr_accessor :lp_mint
      attr_accessor :balances    # Array of 8 balances
      attr_accessor :admin_fees  # Array of 8 admin fees
      attr_accessor :total_volume, :trade_count, :last_trade_slot

      def initialize
        @discriminator = AeX402::AccountDiscriminators::NPOOL
        @authority = nil
        @n_tokens = 0
        @paused = false
        @bump = 0
        @amp = 0
        @fee_bps = AeX402::DEFAULT_FEE_BPS
        @admin_fee_pct = AeX402::ADMIN_FEE_PCT
        @lp_supply = 0
        @mints = Array.new(AeX402::MAX_TOKENS)
        @vaults = Array.new(AeX402::MAX_TOKENS)
        @lp_mint = nil
        @balances = Array.new(AeX402::MAX_TOKENS, 0)
        @admin_fees = Array.new(AeX402::MAX_TOKENS, 0)
        @total_volume = 0
        @trade_count = 0
        @last_trade_slot = 0
      end

      def paused?
        @paused
      end

      # Get active mints (only n_tokens)
      def active_mints
        @mints[0, @n_tokens]
      end

      # Get active vaults (only n_tokens)
      def active_vaults
        @vaults[0, @n_tokens]
      end

      # Get active balances (only n_tokens)
      def active_balances
        @balances[0, @n_tokens]
      end

      # Total value locked (sum of active balances)
      def tvl
        active_balances.sum
      end

      # Parse NPool from binary data
      #
      # @param data [String] Binary data (2048+ bytes)
      # @return [NPool, nil] NPool or nil if invalid
      def self.from_bytes(data)
        return nil if data.nil? || data.bytesize < 800

        # Check discriminator
        disc = data[0, 8]
        return nil unless disc == AeX402::AccountDiscriminators::NPOOL

        npool = new
        npool.discriminator = disc
        offset = 8

        # Authority (32 bytes)
        npool.authority = data[offset, 32]
        offset += 32

        # Flags (3 bytes + 5 padding)
        npool.n_tokens = data[offset].unpack1('C')
        offset += 1
        npool.paused = data[offset].unpack1('C') != 0
        offset += 1
        npool.bump = data[offset].unpack1('C')
        offset += 1
        offset += 5 # _pad[5]

        # Core fields (4 * 8 = 32 bytes)
        npool.amp, npool.fee_bps, npool.admin_fee_pct, npool.lp_supply =
          data[offset, 32].unpack('Q<Q<Q<Q<')
        offset += 32

        # Mints (8 * 32 = 256 bytes)
        npool.mints = Array.new(AeX402::MAX_TOKENS) do |i|
          data[offset + i * 32, 32]
        end
        offset += AeX402::MAX_TOKENS * 32

        # Vaults (8 * 32 = 256 bytes)
        npool.vaults = Array.new(AeX402::MAX_TOKENS) do |i|
          data[offset + i * 32, 32]
        end
        offset += AeX402::MAX_TOKENS * 32

        # LP Mint (32 bytes)
        npool.lp_mint = data[offset, 32]
        offset += 32

        # Balances (8 * 8 = 64 bytes)
        npool.balances = data[offset, 64].unpack('Q<8')
        offset += 64

        # Admin fees (8 * 8 = 64 bytes)
        npool.admin_fees = data[offset, 64].unpack('Q<8')
        offset += 64

        # Volume/trade stats (3 * 8 = 24 bytes)
        npool.total_volume, npool.trade_count, npool.last_trade_slot =
          data[offset, 24].unpack('Q<Q<Q<')

        npool
      end

      def to_h
        {
          discriminator: @discriminator,
          authority: Pool.pubkey_to_base58(@authority),
          n_tokens: @n_tokens,
          paused: @paused,
          bump: @bump,
          amp: @amp,
          fee_bps: @fee_bps,
          admin_fee_pct: @admin_fee_pct,
          lp_supply: @lp_supply,
          mints: @mints.map { |m| Pool.pubkey_to_base58(m) },
          vaults: @vaults.map { |v| Pool.pubkey_to_base58(v) },
          lp_mint: Pool.pubkey_to_base58(@lp_mint),
          balances: @balances,
          admin_fees: @admin_fees,
          total_volume: @total_volume,
          trade_count: @trade_count,
          last_trade_slot: @last_trade_slot
        }
      end
    end
  end
end
