# frozen_string_literal: true

module AeX402
  module Models
    # Pool (2-token) - matches C struct in aex402.c
    # Size: 1024 bytes
    #
    # @example
    #   pool = Pool.from_bytes(binary_data)
    #   puts pool.amp
    #   puts pool.bal0
    #   puts pool.paused?
    #
    class Pool
      BYTE_SIZE = 1024

      # Account header
      attr_accessor :discriminator

      # Pubkeys (6 * 32 = 192 bytes)
      attr_accessor :authority, :mint0, :mint1, :vault0, :vault1, :lp_mint

      # Amp fields (5 * 8 = 40 bytes)
      attr_accessor :amp, :init_amp, :target_amp, :ramp_start, :ramp_stop

      # Fee fields (2 * 8 = 16 bytes)
      attr_accessor :fee_bps, :admin_fee_pct

      # Balance fields (5 * 8 = 40 bytes)
      attr_accessor :bal0, :bal1, :lp_supply, :admin_fee0, :admin_fee1

      # Volume fields (2 * 8 = 16 bytes)
      attr_accessor :vol0, :vol1

      # Flags (5 bytes + 3 padding)
      attr_accessor :paused, :bump, :vault0_bump, :vault1_bump, :lp_mint_bump

      # Pending authority (32 + 8 = 40 bytes)
      attr_accessor :pending_auth, :auth_time

      # Pending amp (8 + 8 = 16 bytes)
      attr_accessor :pending_amp, :amp_time

      # Analytics section
      attr_accessor :trade_count, :trade_sum, :max_price, :min_price
      attr_accessor :hour_slot, :day_slot, :hour_idx, :day_idx

      # Bloom filter (128 bytes)
      attr_accessor :bloom

      # Candles
      attr_accessor :hourly_candles, :daily_candles

      def initialize
        @discriminator = AeX402::AccountDiscriminators::POOL
        @authority = nil
        @mint0 = nil
        @mint1 = nil
        @vault0 = nil
        @vault1 = nil
        @lp_mint = nil
        @amp = 0
        @init_amp = 0
        @target_amp = 0
        @ramp_start = 0
        @ramp_stop = 0
        @fee_bps = AeX402::DEFAULT_FEE_BPS
        @admin_fee_pct = AeX402::ADMIN_FEE_PCT
        @bal0 = 0
        @bal1 = 0
        @lp_supply = 0
        @admin_fee0 = 0
        @admin_fee1 = 0
        @vol0 = 0
        @vol1 = 0
        @paused = false
        @bump = 0
        @vault0_bump = 0
        @vault1_bump = 0
        @lp_mint_bump = 0
        @pending_auth = nil
        @auth_time = 0
        @pending_amp = 0
        @amp_time = 0
        @trade_count = 0
        @trade_sum = 0
        @max_price = 0
        @min_price = 0
        @hour_slot = 0
        @day_slot = 0
        @hour_idx = 0
        @day_idx = 0
        @bloom = "\x00" * AeX402::BLOOM_SIZE
        @hourly_candles = Array.new(AeX402::OHLCV_24H) { Candle.new }
        @daily_candles = Array.new(AeX402::OHLCV_7D) { Candle.new }
      end

      def paused?
        @paused
      end

      # Check if currently ramping amp
      def ramping?
        return false if @ramp_stop.zero? || @ramp_start.zero?

        now = Time.now.to_i
        now >= @ramp_start && now < @ramp_stop
      end

      # Get current effective amp (considering ramping)
      def current_amp(now = Time.now.to_i)
        return @target_amp if now >= @ramp_stop || @ramp_stop == @ramp_start
        return @init_amp if now <= @ramp_start

        elapsed = now - @ramp_start
        duration = @ramp_stop - @ramp_start

        if @target_amp > @init_amp
          diff = @target_amp - @init_amp
          @init_amp + (diff * elapsed / duration)
        else
          diff = @init_amp - @target_amp
          @init_amp - (diff * elapsed / duration)
        end
      end

      # Total value locked (sum of balances)
      def tvl
        @bal0 + @bal1
      end

      # 24h volume
      def volume_24h
        @vol0 + @vol1
      end

      # Parse pool from binary data
      #
      # @param data [String] Binary data (1024+ bytes)
      # @return [Pool, nil] Pool or nil if invalid
      def self.from_bytes(data)
        return nil if data.nil? || data.bytesize < 900

        # Check discriminator
        disc = data[0, 8]
        return nil unless disc == AeX402::AccountDiscriminators::POOL

        pool = new
        pool.discriminator = disc
        offset = 8

        # Pubkeys (6 * 32 = 192 bytes)
        pool.authority = data[offset, 32]
        offset += 32
        pool.mint0 = data[offset, 32]
        offset += 32
        pool.mint1 = data[offset, 32]
        offset += 32
        pool.vault0 = data[offset, 32]
        offset += 32
        pool.vault1 = data[offset, 32]
        offset += 32
        pool.lp_mint = data[offset, 32]
        offset += 32

        # Amp fields (5 * 8 = 40 bytes) - Q< = uint64 LE, q< = int64 LE
        pool.amp, pool.init_amp, pool.target_amp = data[offset, 24].unpack('Q<Q<Q<')
        offset += 24
        pool.ramp_start, pool.ramp_stop = data[offset, 16].unpack('q<q<')
        offset += 16

        # Fee fields (2 * 8 = 16 bytes)
        pool.fee_bps, pool.admin_fee_pct = data[offset, 16].unpack('Q<Q<')
        offset += 16

        # Balance fields (5 * 8 = 40 bytes)
        pool.bal0, pool.bal1, pool.lp_supply, pool.admin_fee0, pool.admin_fee1 =
          data[offset, 40].unpack('Q<Q<Q<Q<Q<')
        offset += 40

        # Volume fields (2 * 8 = 16 bytes)
        pool.vol0, pool.vol1 = data[offset, 16].unpack('Q<Q<')
        offset += 16

        # Flags (5 bytes)
        flags = data[offset, 5].unpack('CCCCC')
        pool.paused = flags[0] != 0
        pool.bump = flags[1]
        pool.vault0_bump = flags[2]
        pool.vault1_bump = flags[3]
        pool.lp_mint_bump = flags[4]
        offset += 8 # 5 bytes + 3 padding

        # Pending authority (32 + 8 = 40 bytes)
        pool.pending_auth = data[offset, 32]
        offset += 32
        pool.auth_time = data[offset, 8].unpack1('q<')
        offset += 8

        # Pending amp (8 + 8 = 16 bytes)
        pool.pending_amp, pool.amp_time = data[offset, 16].unpack('Q<q<')
        offset += 16

        # Analytics section
        pool.trade_count, pool.trade_sum = data[offset, 16].unpack('Q<Q<')
        offset += 16
        pool.max_price, pool.min_price, pool.hour_slot, pool.day_slot =
          data[offset, 16].unpack('VVVV')
        offset += 16
        pool.hour_idx, pool.day_idx = data[offset, 2].unpack('CC')
        offset += 8 # 2 bytes + 6 padding

        # Bloom filter (128 bytes)
        pool.bloom = data[offset, AeX402::BLOOM_SIZE]
        offset += AeX402::BLOOM_SIZE

        # Hourly candles (24 * 12 = 288 bytes)
        pool.hourly_candles = Array.new(AeX402::OHLCV_24H) do |i|
          Candle.from_bytes(data, offset + i * Candle::BYTE_SIZE)
        end
        offset += AeX402::OHLCV_24H * Candle::BYTE_SIZE

        # Daily candles (7 * 12 = 84 bytes)
        pool.daily_candles = Array.new(AeX402::OHLCV_7D) do |i|
          Candle.from_bytes(data, offset + i * Candle::BYTE_SIZE)
        end

        pool
      end

      # Convert pubkey bytes to base58 string
      #
      # @param pubkey_bytes [String] 32-byte pubkey
      # @return [String] Base58 encoded string
      def self.pubkey_to_base58(pubkey_bytes)
        return nil if pubkey_bytes.nil?

        # Using simple Base58 encoding
        require 'base58'
        Base58.binary_to_base58(pubkey_bytes, :bitcoin)
      rescue LoadError
        # Return hex if base58 gem not available
        pubkey_bytes.unpack1('H*')
      end

      def authority_base58
        self.class.pubkey_to_base58(@authority)
      end

      def mint0_base58
        self.class.pubkey_to_base58(@mint0)
      end

      def mint1_base58
        self.class.pubkey_to_base58(@mint1)
      end

      def vault0_base58
        self.class.pubkey_to_base58(@vault0)
      end

      def vault1_base58
        self.class.pubkey_to_base58(@vault1)
      end

      def lp_mint_base58
        self.class.pubkey_to_base58(@lp_mint)
      end

      def to_h
        {
          discriminator: @discriminator,
          authority: authority_base58,
          mint0: mint0_base58,
          mint1: mint1_base58,
          vault0: vault0_base58,
          vault1: vault1_base58,
          lp_mint: lp_mint_base58,
          amp: @amp,
          init_amp: @init_amp,
          target_amp: @target_amp,
          ramp_start: @ramp_start,
          ramp_stop: @ramp_stop,
          fee_bps: @fee_bps,
          admin_fee_pct: @admin_fee_pct,
          bal0: @bal0,
          bal1: @bal1,
          lp_supply: @lp_supply,
          admin_fee0: @admin_fee0,
          admin_fee1: @admin_fee1,
          vol0: @vol0,
          vol1: @vol1,
          paused: @paused,
          bump: @bump,
          vault0_bump: @vault0_bump,
          vault1_bump: @vault1_bump,
          lp_mint_bump: @lp_mint_bump,
          trade_count: @trade_count,
          trade_sum: @trade_sum,
          max_price: @max_price,
          min_price: @min_price,
          hour_slot: @hour_slot,
          day_slot: @day_slot,
          hour_idx: @hour_idx,
          day_idx: @day_idx,
          hourly_candles: @hourly_candles.map(&:to_h),
          daily_candles: @daily_candles.map(&:to_h)
        }
      end
    end
  end
end
