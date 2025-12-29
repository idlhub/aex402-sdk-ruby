# AeX402 Ruby SDK

Ruby SDK for the AeX402 Hybrid StableSwap AMM on Solana.

## Features

- **Account Parsing**: Parse Pool, NPool, Farm, Lottery, and other account types from binary data
- **Instruction Building**: Build all instruction data for swaps, liquidity, farming, lottery, etc.
- **Math Module**: Off-chain StableSwap math for simulation (calc_d, calc_y, simulate_swap)
- **PDA Derivation**: Derive program addresses for pools, farms, vaults, etc.
- **Full Type Coverage**: Models for all AeX402 account types

## Installation

Add this line to your Gemfile:

```ruby
gem 'aex402', path: 'path/to/sdk/ruby'
```

Or install directly:

```bash
gem build aex402.gemspec
gem install aex402-0.1.0.gem
```

## Quick Start

```ruby
require 'aex402'

# === Parse Account Data ===
# Parse a pool account from binary data
pool = AeX402::AccountParser.parse_pool(binary_data)
puts "Pool amp: #{pool.amp}"
puts "Pool balances: #{pool.bal0}, #{pool.bal1}"
puts "Pool paused: #{pool.paused?}"

# Auto-detect account type
account = AeX402::AccountParser.parse_auto(binary_data)

# === Build Instructions ===
# Build a swap instruction
swap_data = AeX402::InstructionBuilder.swap_t0_t1(
  amount_in: 1_000_000,
  min_out: 990_000
)

# Build add liquidity instruction
add_liq_data = AeX402::InstructionBuilder.add_liquidity(
  amount0: 1_000_000,
  amount1: 1_000_000,
  min_lp: 900_000
)

# === Simulate Swaps ===
output = AeX402::Math.simulate_swap(
  bal_in: 1_000_000_000,
  bal_out: 1_000_000_000,
  amount_in: 1_000_000,
  amp: 100,
  fee_bps: 30
)
puts "Expected output: #{output}"

# Calculate price impact
impact = AeX402::Math.calc_price_impact(
  bal_in: 1_000_000_000,
  bal_out: 1_000_000_000,
  amount_in: 10_000_000,
  amp: 100,
  fee_bps: 30
)
puts "Price impact: #{(impact * 100).round(2)}%"

# === Derive PDAs ===
mint0_bytes = AeX402::PDA.base58_decode('So11111111111111111111111111111111111111112')
mint1_bytes = AeX402::PDA.base58_decode('EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v')

pool_pda, bump = AeX402::PDA.derive_pool(mint0_bytes, mint1_bytes)
pool_address = AeX402::PDA.base58_encode(pool_pda)
puts "Pool address: #{pool_address}"
```

## Modules

### AeX402::Constants

Program ID, discriminators, error codes, and other constants.

```ruby
AeX402::PROGRAM_ID                    # => "3AMM53MsJZy2Jvf7PeHHga3bsGjWV4TSaYz29WUtcdje"
AeX402::Discriminators::SWAP          # => 8-byte binary string
AeX402::AccountDiscriminators::POOL   # => "POOLSWAP"
AeX402::ErrorCodes::SLIPPAGE_EXCEEDED # => 6004
AeX402::ErrorCodes::MESSAGES[6004]    # => "Slippage exceeded"
```

### AeX402::Models

Data classes for all account types:

- `Candle` - OHLCV candle (12 bytes, delta-encoded)
- `Pool` - 2-token pool (1024 bytes)
- `NPool` - N-token pool (2048 bytes)
- `Farm` - Farming period
- `UserFarm` - User farming position
- `Lottery` - Lottery state
- `LotteryEntry` - User lottery entry

### AeX402::AccountParser

Parse binary account data:

```ruby
# Parse specific account types
pool = AeX402::AccountParser.parse_pool(data)
npool = AeX402::AccountParser.parse_npool(data)
farm = AeX402::AccountParser.parse_farm(data)
user_farm = AeX402::AccountParser.parse_user_farm(data)
lottery = AeX402::AccountParser.parse_lottery(data)

# Auto-detect type
account = AeX402::AccountParser.parse_auto(data)

# Check account type
type = AeX402::AccountParser.account_type(data)
# => :pool, :npool, :farm, :ufarm, :lottery, etc.

# Parse TWAP result
result = AeX402::AccountParser.parse_twap_result(encoded_u64)
# => { price: 1000000, samples: 24, confidence: 9500, ... }
```

### AeX402::InstructionBuilder

Build instruction data for all handlers:

```ruby
# Pool Creation
AeX402::InstructionBuilder.create_pool(amp: 100, bump: 255)
AeX402::InstructionBuilder.init_t0_vault
AeX402::InstructionBuilder.init_t1_vault
AeX402::InstructionBuilder.init_lp_mint

# Swaps
AeX402::InstructionBuilder.swap(from: 0, to: 1, amount_in: 1e6, min_out: 9e5, deadline: Time.now.to_i + 300)
AeX402::InstructionBuilder.swap_t0_t1(amount_in: 1e6, min_out: 9e5)
AeX402::InstructionBuilder.swap_t1_t0(amount_in: 1e6, min_out: 9e5)
AeX402::InstructionBuilder.swap_n(from_idx: 0, to_idx: 2, amount_in: 1e6, min_out: 9e5)

# Liquidity
AeX402::InstructionBuilder.add_liquidity(amount0: 1e6, amount1: 1e6, min_lp: 9e5)
AeX402::InstructionBuilder.add_liquidity_single(amount_in: 1e6, min_lp: 9e5)
AeX402::InstructionBuilder.remove_liquidity(lp_amount: 1e6, min0: 4e5, min1: 4e5)

# Admin
AeX402::InstructionBuilder.set_pause(paused: true)
AeX402::InstructionBuilder.update_fee(fee_bps: 50)
AeX402::InstructionBuilder.commit_amp(target_amp: 200)
AeX402::InstructionBuilder.ramp_amp(target_amp: 200, duration: 86400)

# Farming
AeX402::InstructionBuilder.create_farm(reward_rate: 1e9, start_time: t, end_time: t + 86400)
AeX402::InstructionBuilder.stake_lp(amount: 1e6)
AeX402::InstructionBuilder.unstake_lp(amount: 1e6)
AeX402::InstructionBuilder.claim_farm

# Lottery
AeX402::InstructionBuilder.create_lottery(ticket_price: 1e6, end_time: t + 86400)
AeX402::InstructionBuilder.enter_lottery(ticket_count: 10)
AeX402::InstructionBuilder.draw_lottery(random_seed: rand(2**64))

# Oracle
AeX402::InstructionBuilder.get_twap(window: AeX402::TwapWindow::HOUR_24)

# Governance
AeX402::InstructionBuilder.gov_propose(prop_type: 1, value: 50)
AeX402::InstructionBuilder.gov_vote(vote_for: true)
AeX402::InstructionBuilder.gov_execute

# Concentrated Liquidity
AeX402::InstructionBuilder.init_cl_pool
AeX402::InstructionBuilder.cl_mint(tick_lower: -1000, tick_upper: 1000, liquidity: 1e12)
AeX402::InstructionBuilder.cl_burn(liquidity: 1e12)

# Flash Loans
AeX402::InstructionBuilder.flash_loan(amount0: 1e9, amount1: 0)
AeX402::InstructionBuilder.flash_repay(amount0: 1e9 + fee, amount1: 0)

# ML Brain
AeX402::InstructionBuilder.init_ml(is_stable: true, min_fee: 10, max_fee: 100)
AeX402::InstructionBuilder.train_ml
```

### AeX402::Math

Off-chain StableSwap math:

```ruby
# Calculate invariant D
d = AeX402::Math.calc_d(1_000_000_000, 1_000_000_000, 100)

# Calculate output balance
y = AeX402::Math.calc_y(1_001_000_000, d, 100)

# Simulate swap (returns output after fees)
output = AeX402::Math.simulate_swap(
  bal_in: 1e9,
  bal_out: 1e9,
  amount_in: 1e6,
  amp: 100,
  fee_bps: 30
)

# Calculate LP tokens for deposit
lp = AeX402::Math.calc_lp_tokens(
  amt0: 1e6,
  amt1: 1e6,
  bal0: 1e9,
  bal1: 1e9,
  lp_supply: 1e9,
  amp: 100
)

# Calculate withdrawal amounts
result = AeX402::Math.calc_withdraw(
  lp_amount: 1e6,
  bal0: 1e9,
  bal1: 1e9,
  lp_supply: 1e9
)
# => { amount0: 1e6, amount1: 1e6 }

# Get current amp during ramping
current = AeX402::Math.get_current_amp(
  amp: 100,
  target_amp: 200,
  ramp_start: start_time,
  ramp_end: end_time,
  now: Time.now.to_i
)

# Calculate price impact
impact = AeX402::Math.calc_price_impact(
  bal_in: 1e9,
  bal_out: 1e9,
  amount_in: 1e7,
  amp: 100,
  fee_bps: 30
)
# => 0.01 (1%)

# Calculate minimum output with slippage
min_out = AeX402::Math.calc_min_output(expected_output, 100) # 1% slippage

# Calculate virtual price
vp = AeX402::Math.calc_virtual_price(
  bal0: 1e9,
  bal1: 1e9,
  lp_supply: 1e9,
  amp: 100
)

# N-token pool math
d = AeX402::Math.calc_d_n([1e9, 1e9, 1e9], 100)
output = AeX402::Math.simulate_swap_n(
  balances: [1e9, 1e9, 1e9],
  from_idx: 0,
  to_idx: 2,
  amount_in: 1e6,
  amp: 100,
  fee_bps: 30
)
```

### AeX402::PDA

PDA derivation utilities:

```ruby
# Derive pool PDA
pda, bump = AeX402::PDA.derive_pool(mint0_bytes, mint1_bytes)

# Derive with ordered mints (smaller first)
pda, bump, mint0, mint1 = AeX402::PDA.derive_pool_ordered(mint_a, mint_b)

# Other PDAs
farm_pda, bump = AeX402::PDA.derive_farm(pool_bytes)
user_farm_pda, bump = AeX402::PDA.derive_user_farm(farm_bytes, user_bytes)
lottery_pda, bump = AeX402::PDA.derive_lottery(pool_bytes)
vault0_pda, bump = AeX402::PDA.derive_vault0(pool_bytes)
vault1_pda, bump = AeX402::PDA.derive_vault1(pool_bytes)
lp_mint_pda, bump = AeX402::PDA.derive_lp_mint(pool_bytes)
ml_brain_pda, bump = AeX402::PDA.derive_ml_brain(pool_bytes)
registry_pda, bump = AeX402::PDA.derive_registry

# Base58 encoding/decoding
bytes = AeX402::PDA.base58_decode('So11111111111111111111111111111111111111112')
address = AeX402::PDA.base58_encode(bytes)
```

## Error Codes

```ruby
AeX402::ErrorCodes::PAUSED              # 6000
AeX402::ErrorCodes::INVALID_AMP         # 6001
AeX402::ErrorCodes::MATH_OVERFLOW       # 6002
AeX402::ErrorCodes::ZERO_AMOUNT         # 6003
AeX402::ErrorCodes::SLIPPAGE_EXCEEDED   # 6004
AeX402::ErrorCodes::INVALID_INVARIANT   # 6005
AeX402::ErrorCodes::INSUFFICIENT_LIQ    # 6006
AeX402::ErrorCodes::VAULT_MISMATCH      # 6007
AeX402::ErrorCodes::EXPIRED             # 6008
AeX402::ErrorCodes::ALREADY_INITIALIZED # 6009
AeX402::ErrorCodes::UNAUTHORIZED        # 6010
AeX402::ErrorCodes::CIRCUIT_BREAKER     # 6018
AeX402::ErrorCodes::ORACLE_ERROR        # 6019
AeX402::ErrorCodes::FLASH_ERROR         # 6025
# ... and more

# Get error message
AeX402::ErrorCodes::MESSAGES[6004] # => "Slippage exceeded"
```

## Development

```bash
# Install dependencies
bundle install

# Run tests
bundle exec rspec

# Run linter
bundle exec rubocop
```

## Requirements

- Ruby >= 2.7
- base58 gem (optional, for Base58 encoding)
- ed25519 gem (optional, for signature verification)

## License

MIT
