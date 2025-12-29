# frozen_string_literal: true

# AeX402 Ruby SDK
# Hybrid StableSwap AMM for Solana
#
# @example
#   require 'aex402'
#
#   # Parse pool data
#   pool = AeX402::AccountParser.parse_pool(binary_data)
#
#   # Build swap instruction
#   ix_data = AeX402::InstructionBuilder.swap_t0_t1(
#     amount_in: 1_000_000,
#     min_out: 990_000
#   )
#
#   # Simulate swap
#   output = AeX402::Math.simulate_swap(
#     bal_in: 1_000_000_000,
#     bal_out: 1_000_000_000,
#     amount_in: 1_000_000,
#     amp: 100,
#     fee_bps: 30
#   )
#
module AeX402
  VERSION = '0.1.0'
end

require_relative 'aex402/constants'
require_relative 'aex402/models/candle'
require_relative 'aex402/models/pool'
require_relative 'aex402/models/npool'
require_relative 'aex402/models/farm'
require_relative 'aex402/models/user_farm'
require_relative 'aex402/models/lottery'
require_relative 'aex402/models/lottery_entry'
require_relative 'aex402/account_parser'
require_relative 'aex402/instruction_builder'
require_relative 'aex402/math'
require_relative 'aex402/pda'
