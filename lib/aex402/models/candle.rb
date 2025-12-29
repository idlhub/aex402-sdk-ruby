# frozen_string_literal: true

module AeX402
  module Models
    # Candle (12 bytes, delta-encoded OHLCV)
    #
    # @example Decoding a candle
    #   candle = Candle.new(
    #     open: 1_000_000,
    #     high_d: 5000,
    #     low_d: 3000,
    #     close_d: 2000,
    #     volume: 100
    #   )
    #   decoded = candle.decode
    #   decoded[:high] # => 1_005_000
    #   decoded[:low]  # => 997_000
    #
    class Candle
      BYTE_SIZE = 12

      attr_accessor :open, :high_d, :low_d, :close_d, :volume

      # @param open [Integer] Base price (scaled 1e6)
      # @param high_d [Integer] High delta (high = open + high_d)
      # @param low_d [Integer] Low delta (low = open - low_d)
      # @param close_d [Integer] Close delta signed (close = open + close_d)
      # @param volume [Integer] Volume in 1e9 units
      def initialize(open: 0, high_d: 0, low_d: 0, close_d: 0, volume: 0)
        @open = open
        @high_d = high_d
        @low_d = low_d
        @close_d = close_d
        @volume = volume
      end

      # Decode the candle to absolute OHLCV values
      #
      # @return [Hash] Hash with :open, :high, :low, :close, :volume keys
      def decode
        {
          open: @open,
          high: @open + @high_d,
          low: @open - @low_d,
          close: @open + @close_d,
          volume: @volume
        }
      end

      # Get decoded prices as float (divide by 1e6)
      #
      # @return [Hash] Hash with float prices
      def to_float
        {
          open: @open / 1_000_000.0,
          high: (@open + @high_d) / 1_000_000.0,
          low: (@open - @low_d) / 1_000_000.0,
          close: (@open + @close_d) / 1_000_000.0,
          volume: @volume
        }
      end

      # Parse candle from binary data
      #
      # @param data [String] Binary data (12 bytes)
      # @param offset [Integer] Offset into data
      # @return [Candle]
      def self.from_bytes(data, offset = 0)
        # V = uint32 LE, v = uint16 LE, s< = int16 LE
        values = data[offset, BYTE_SIZE].unpack('Vvvs<v')
        new(
          open: values[0],
          high_d: values[1],
          low_d: values[2],
          close_d: values[3],
          volume: values[4]
        )
      end

      # Serialize candle to binary
      #
      # @return [String] Binary data (12 bytes)
      def to_bytes
        [@open, @high_d, @low_d, @close_d, @volume].pack('Vvvs<v')
      end

      def to_h
        {
          open: @open,
          high_d: @high_d,
          low_d: @low_d,
          close_d: @close_d,
          volume: @volume
        }
      end

      def ==(other)
        return false unless other.is_a?(Candle)

        @open == other.open &&
          @high_d == other.high_d &&
          @low_d == other.low_d &&
          @close_d == other.close_d &&
          @volume == other.volume
      end
    end
  end
end
