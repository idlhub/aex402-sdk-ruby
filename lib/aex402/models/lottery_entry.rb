# frozen_string_literal: true

module AeX402
  module Models
    # LotteryEntry - matches C struct in aex402.c
    # Size: ~88 bytes
    #
    # @example
    #   entry = LotteryEntry.from_bytes(binary_data)
    #   puts entry.ticket_count
    #   puts entry.winner?
    #
    class LotteryEntry
      BYTE_SIZE = 88

      attr_accessor :discriminator
      attr_accessor :owner
      attr_accessor :lottery
      attr_accessor :ticket_start
      attr_accessor :ticket_count

      def initialize
        @discriminator = AeX402::AccountDiscriminators::LOTENTRY
        @owner = nil
        @lottery = nil
        @ticket_start = 0
        @ticket_count = 0
      end

      # Get the range of ticket numbers owned
      def ticket_range
        (@ticket_start...(@ticket_start + @ticket_count))
      end

      # Check if this entry contains the winning ticket
      #
      # @param winning_ticket [Integer] The winning ticket number
      # @return [Boolean]
      def winner?(winning_ticket)
        ticket_range.include?(winning_ticket)
      end

      # Parse LotteryEntry from binary data
      #
      # @param data [String] Binary data (88+ bytes)
      # @return [LotteryEntry, nil] LotteryEntry or nil if invalid
      def self.from_bytes(data)
        return nil if data.nil? || data.bytesize < BYTE_SIZE

        # Check discriminator
        disc = data[0, 8]
        return nil unless disc == AeX402::AccountDiscriminators::LOTENTRY

        entry = new
        entry.discriminator = disc
        offset = 8

        # Pubkeys (2 * 32 = 64 bytes)
        entry.owner = data[offset, 32]
        offset += 32
        entry.lottery = data[offset, 32]
        offset += 32

        # Core fields (2 * 8 = 16 bytes)
        entry.ticket_start, entry.ticket_count = data[offset, 16].unpack('Q<Q<')

        entry
      end

      def to_h
        {
          discriminator: @discriminator,
          owner: Pool.pubkey_to_base58(@owner),
          lottery: Pool.pubkey_to_base58(@lottery),
          ticket_start: @ticket_start,
          ticket_count: @ticket_count
        }
      end
    end
  end
end
