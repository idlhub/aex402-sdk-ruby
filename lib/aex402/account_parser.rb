# frozen_string_literal: true

module AeX402
  # Account parser for deserializing on-chain account data
  #
  # @example
  #   pool = AeX402::AccountParser.parse_pool(binary_data)
  #   npool = AeX402::AccountParser.parse_npool(binary_data)
  #   farm = AeX402::AccountParser.parse_farm(binary_data)
  #
  module AccountParser
    class << self
      # Parse Pool from binary data
      #
      # @param data [String] Binary account data
      # @return [Models::Pool, nil]
      def parse_pool(data)
        Models::Pool.from_bytes(data)
      end

      # Parse NPool from binary data
      #
      # @param data [String] Binary account data
      # @return [Models::NPool, nil]
      def parse_npool(data)
        Models::NPool.from_bytes(data)
      end

      # Parse Farm from binary data
      #
      # @param data [String] Binary account data
      # @return [Models::Farm, nil]
      def parse_farm(data)
        Models::Farm.from_bytes(data)
      end

      # Parse UserFarm from binary data
      #
      # @param data [String] Binary account data
      # @return [Models::UserFarm, nil]
      def parse_user_farm(data)
        Models::UserFarm.from_bytes(data)
      end

      # Parse Lottery from binary data
      #
      # @param data [String] Binary account data
      # @return [Models::Lottery, nil]
      def parse_lottery(data)
        Models::Lottery.from_bytes(data)
      end

      # Parse LotteryEntry from binary data
      #
      # @param data [String] Binary account data
      # @return [Models::LotteryEntry, nil]
      def parse_lottery_entry(data)
        Models::LotteryEntry.from_bytes(data)
      end

      # Automatically detect and parse account type based on discriminator
      #
      # @param data [String] Binary account data
      # @return [Object, nil] Parsed account or nil if unknown type
      def parse_auto(data)
        return nil if data.nil? || data.bytesize < 8

        disc = data[0, 8]

        case disc
        when AccountDiscriminators::POOL
          parse_pool(data)
        when AccountDiscriminators::NPOOL
          parse_npool(data)
        when AccountDiscriminators::FARM
          parse_farm(data)
        when AccountDiscriminators::UFARM
          parse_user_farm(data)
        when AccountDiscriminators::LOTTERY
          parse_lottery(data)
        when AccountDiscriminators::LOTENTRY
          parse_lottery_entry(data)
        else
          nil
        end
      end

      # Get account type from discriminator
      #
      # @param data [String] Binary account data
      # @return [Symbol, nil] Account type or nil if unknown
      def account_type(data)
        return nil if data.nil? || data.bytesize < 8

        disc = data[0, 8]

        AccountDiscriminators.constants.each do |const|
          return const.downcase if AccountDiscriminators.const_get(const) == disc
        end

        nil
      end

      # Validate account discriminator
      #
      # @param data [String] Binary account data
      # @param expected [String] Expected discriminator
      # @return [Boolean]
      def valid_discriminator?(data, expected)
        return false if data.nil? || data.bytesize < 8

        data[0, 8] == expected
      end

      # Parse TWAP result from u64
      #
      # @param encoded [Integer] Encoded TWAP result
      # @return [Hash] Hash with :price, :samples, :confidence
      def parse_twap_result(encoded)
        price = encoded & 0xFFFFFFFF
        samples = (encoded >> 32) & 0xFFFF
        confidence = (encoded >> 48) & 0xFFFF

        {
          price: price,
          samples: samples,
          confidence: confidence,
          price_float: price / 1_000_000.0,
          confidence_percent: confidence / 100.0
        }
      end
    end
  end
end
