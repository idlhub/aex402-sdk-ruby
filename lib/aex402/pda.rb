# frozen_string_literal: true

require 'digest'

module AeX402
  # PDA (Program Derived Address) utilities for deriving account addresses
  #
  # @example
  #   # Derive pool PDA
  #   pool_address, bump = AeX402::PDA.derive_pool(mint0_bytes, mint1_bytes)
  #
  #   # Derive farm PDA
  #   farm_address, bump = AeX402::PDA.derive_farm(pool_bytes)
  #
  module PDA
    # Maximum number of attempts to find valid PDA (bump search)
    MAX_SEED_BUMP = 255

    class << self
      # Derive pool PDA from mint addresses
      #
      # @param mint0 [String] 32-byte mint0 pubkey
      # @param mint1 [String] 32-byte mint1 pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_pool(mint0, mint1, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['pool'.b, mint0, mint1],
          program_id
        )
      end

      # Derive farm PDA from pool address
      #
      # @param pool [String] 32-byte pool pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_farm(pool, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['farm'.b, pool],
          program_id
        )
      end

      # Derive user farm PDA from farm and user addresses
      #
      # @param farm [String] 32-byte farm pubkey
      # @param user [String] 32-byte user pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_user_farm(farm, user, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['user_farm'.b, farm, user],
          program_id
        )
      end

      # Derive lottery PDA from pool address
      #
      # @param pool [String] 32-byte pool pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_lottery(pool, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['lottery'.b, pool],
          program_id
        )
      end

      # Derive lottery entry PDA from lottery and user addresses
      #
      # @param lottery [String] 32-byte lottery pubkey
      # @param user [String] 32-byte user pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_lottery_entry(lottery, user, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['lottery_entry'.b, lottery, user],
          program_id
        )
      end

      # Derive vault PDA for token 0
      #
      # @param pool [String] 32-byte pool pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_vault0(pool, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['vault0'.b, pool],
          program_id
        )
      end

      # Derive vault PDA for token 1
      #
      # @param pool [String] 32-byte pool pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_vault1(pool, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['vault1'.b, pool],
          program_id
        )
      end

      # Derive LP mint PDA
      #
      # @param pool [String] 32-byte pool pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_lp_mint(pool, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['lp_mint'.b, pool],
          program_id
        )
      end

      # Derive ML brain PDA
      #
      # @param pool [String] 32-byte pool pubkey
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_ml_brain(pool, program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['ml_brain'.b, pool],
          program_id
        )
      end

      # Derive registry PDA
      #
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer)] [pda_bytes, bump]
      def derive_registry(program_id = nil)
        program_id ||= decode_program_id
        find_program_address(
          ['registry'.b],
          program_id
        )
      end

      # Create a PDA (Program Derived Address) from seeds
      # This is a simplified implementation that doesn't perform full ed25519 validation
      #
      # @param seeds [Array<String>] Array of seed bytes
      # @param program_id [String] 32-byte program ID
      # @param bump [Integer] Bump seed (0-255)
      # @return [String, nil] 32-byte PDA or nil if on curve
      def create_program_address(seeds, program_id, bump)
        all_seeds = seeds + [bump.chr] + [program_id] + ['ProgramDerivedAddress'.b]
        hash_input = all_seeds.join

        # SHA256 hash
        hash = Digest::SHA256.digest(hash_input)

        # In a real implementation, we'd check if the point is on the ed25519 curve
        # For now, we return the hash as the address
        hash
      end

      # Find a valid PDA by searching for a valid bump
      #
      # @param seeds [Array<String>] Array of seed bytes
      # @param program_id [String] 32-byte program ID
      # @return [Array(String, Integer)] [pda_bytes, bump]
      # @raise [RuntimeError] If no valid PDA found
      def find_program_address(seeds, program_id)
        bump = MAX_SEED_BUMP

        bump.downto(0) do |b|
          begin
            address = create_program_address(seeds, program_id, b)
            # In a real implementation, we'd validate the address is off-curve
            return [address, b] if address
          rescue StandardError
            next
          end
        end

        raise 'Unable to find valid PDA'
      end

      # Decode base58 program ID to bytes
      #
      # @return [String] 32-byte program ID
      def decode_program_id
        base58_decode(PROGRAM_ID)
      end

      # Base58 decode (Bitcoin alphabet)
      #
      # @param str [String] Base58 encoded string
      # @return [String] Decoded bytes
      def base58_decode(str)
        alphabet = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'

        num = 0
        str.each_char do |c|
          num = num * 58 + alphabet.index(c)
        end

        # Convert to bytes
        bytes = []
        while num.positive?
          bytes.unshift(num & 0xFF)
          num >>= 8
        end

        # Add leading zeros for leading '1's
        str.each_char do |c|
          break if c != '1'

          bytes.unshift(0)
        end

        # Pad to 32 bytes
        bytes.unshift(0) while bytes.length < 32

        bytes.pack('C*')
      end

      # Base58 encode (Bitcoin alphabet)
      #
      # @param bytes [String] Bytes to encode
      # @return [String] Base58 encoded string
      def base58_encode(bytes)
        alphabet = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz'

        # Convert bytes to number
        num = bytes.unpack('C*').reduce(0) { |acc, b| (acc << 8) + b }

        str = ''
        while num.positive?
          str = alphabet[num % 58] + str
          num /= 58
        end

        # Add leading '1's for leading zero bytes
        bytes.each_byte do |b|
          break if b != 0

          str = '1' + str
        end

        str
      end

      # Derive pool with ordered mints (smaller first)
      # Ensures consistent PDA regardless of mint order
      #
      # @param mint_a [String] First mint pubkey bytes
      # @param mint_b [String] Second mint pubkey bytes
      # @param program_id [String] Program ID bytes (optional)
      # @return [Array(String, Integer, String, String)] [pda, bump, mint0, mint1]
      def derive_pool_ordered(mint_a, mint_b, program_id = nil)
        # Order mints lexicographically
        mint0, mint1 = mint_a < mint_b ? [mint_a, mint_b] : [mint_b, mint_a]
        pda, bump = derive_pool(mint0, mint1, program_id)
        [pda, bump, mint0, mint1]
      end
    end
  end
end
