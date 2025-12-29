# frozen_string_literal: true

module AeX402
  module Models
    # Lottery - matches C struct in aex402.c
    # Size: ~152 bytes
    #
    # @example
    #   lottery = Lottery.from_bytes(binary_data)
    #   puts lottery.ticket_price
    #   puts lottery.prize_pool
    #
    class Lottery
      BYTE_SIZE = 152

      attr_accessor :discriminator
      attr_accessor :pool
      attr_accessor :authority
      attr_accessor :lottery_vault
      attr_accessor :ticket_price
      attr_accessor :total_tickets
      attr_accessor :prize_pool
      attr_accessor :end_time
      attr_accessor :winning_ticket
      attr_accessor :drawn
      attr_accessor :claimed

      def initialize
        @discriminator = AeX402::AccountDiscriminators::LOTTERY
        @pool = nil
        @authority = nil
        @lottery_vault = nil
        @ticket_price = 0
        @total_tickets = 0
        @prize_pool = 0
        @end_time = 0
        @winning_ticket = 0
        @drawn = false
        @claimed = false
      end

      # Check if lottery is active (can buy tickets)
      def active?(now = Time.now.to_i)
        now < @end_time && !@drawn
      end

      # Check if lottery has ended but not drawn
      def awaiting_draw?(now = Time.now.to_i)
        now >= @end_time && !@drawn
      end

      # Check if lottery is ready to claim
      def claimable?
        @drawn && !@claimed
      end

      # Check if lottery is fully complete
      def completed?
        @drawn && @claimed
      end

      # Parse Lottery from binary data
      #
      # @param data [String] Binary data (152+ bytes)
      # @return [Lottery, nil] Lottery or nil if invalid
      def self.from_bytes(data)
        return nil if data.nil? || data.bytesize < BYTE_SIZE

        # Check discriminator
        disc = data[0, 8]
        return nil unless disc == AeX402::AccountDiscriminators::LOTTERY

        lottery = new
        lottery.discriminator = disc
        offset = 8

        # Pubkeys (3 * 32 = 96 bytes)
        lottery.pool = data[offset, 32]
        offset += 32
        lottery.authority = data[offset, 32]
        offset += 32
        lottery.lottery_vault = data[offset, 32]
        offset += 32

        # Core fields (5 * 8 = 40 bytes)
        lottery.ticket_price, lottery.total_tickets, lottery.prize_pool,
          end_time, lottery.winning_ticket =
          data[offset, 40].unpack('Q<Q<Q<q<Q<')
        lottery.end_time = end_time
        offset += 40

        # Flags (2 bytes + 6 padding)
        lottery.drawn = data[offset].unpack1('C') != 0
        lottery.claimed = data[offset + 1].unpack1('C') != 0

        lottery
      end

      def to_h
        {
          discriminator: @discriminator,
          pool: Pool.pubkey_to_base58(@pool),
          authority: Pool.pubkey_to_base58(@authority),
          lottery_vault: Pool.pubkey_to_base58(@lottery_vault),
          ticket_price: @ticket_price,
          total_tickets: @total_tickets,
          prize_pool: @prize_pool,
          end_time: @end_time,
          winning_ticket: @winning_ticket,
          drawn: @drawn,
          claimed: @claimed
        }
      end
    end
  end
end
