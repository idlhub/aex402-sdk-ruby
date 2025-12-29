# frozen_string_literal: true

require_relative '../lib/aex402'

RSpec.describe AeX402 do
  describe 'VERSION' do
    it 'has a version number' do
      expect(AeX402::VERSION).not_to be_nil
      expect(AeX402::VERSION).to eq('0.1.0')
    end
  end

  describe 'Constants' do
    it 'has correct PROGRAM_ID' do
      expect(AeX402::PROGRAM_ID).to eq('3AMM53MsJZy2Jvf7PeHHga3bsGjWV4TSaYz29WUtcdje')
    end

    it 'has correct pool constants' do
      expect(AeX402::MIN_AMP).to eq(1)
      expect(AeX402::MAX_AMP).to eq(100_000)
      expect(AeX402::DEFAULT_FEE_BPS).to eq(30)
      expect(AeX402::NEWTON_ITERATIONS).to eq(255)
      expect(AeX402::MAX_TOKENS).to eq(8)
    end

    it 'has discriminators as 8-byte strings' do
      expect(AeX402::Discriminators::SWAP.bytesize).to eq(8)
      expect(AeX402::Discriminators::ADDLIQ.bytesize).to eq(8)
      expect(AeX402::Discriminators::CREATEPOOL.bytesize).to eq(8)
    end
  end
end

RSpec.describe AeX402::Math do
  describe '.calc_d' do
    it 'returns 0 for zero balances' do
      expect(AeX402::Math.calc_d(0, 0, 100)).to eq(0)
    end

    it 'calculates invariant for equal balances' do
      d = AeX402::Math.calc_d(1_000_000_000, 1_000_000_000, 100)
      expect(d).to be_within(1000).of(2_000_000_000)
    end

    it 'calculates invariant for unequal balances' do
      d = AeX402::Math.calc_d(1_000_000_000, 500_000_000, 100)
      expect(d).to be > 1_500_000_000
      expect(d).to be < 2_000_000_000
    end
  end

  describe '.calc_y' do
    it 'calculates output balance' do
      d = AeX402::Math.calc_d(1_000_000_000, 1_000_000_000, 100)
      x_new = 1_001_000_000 # Adding 1M tokens
      y = AeX402::Math.calc_y(x_new, d, 100)

      expect(y).to be_present
      expect(y).to be < 1_000_000_000 # Output balance should decrease
    end
  end

  describe '.simulate_swap' do
    it 'simulates a swap with fees' do
      output = AeX402::Math.simulate_swap(
        bal_in: 1_000_000_000,
        bal_out: 1_000_000_000,
        amount_in: 1_000_000,
        amp: 100,
        fee_bps: 30
      )

      expect(output).to be_present
      expect(output).to be > 0
      expect(output).to be < 1_000_000 # Should be less due to curve + fees
    end

    it 'returns less output for larger swaps (price impact)' do
      small_swap = AeX402::Math.simulate_swap(
        bal_in: 1_000_000_000,
        bal_out: 1_000_000_000,
        amount_in: 1_000_000,
        amp: 100,
        fee_bps: 30
      )

      large_swap = AeX402::Math.simulate_swap(
        bal_in: 1_000_000_000,
        bal_out: 1_000_000_000,
        amount_in: 100_000_000,
        amp: 100,
        fee_bps: 30
      )

      # Rate should be worse for larger swaps
      small_rate = small_swap.to_f / 1_000_000
      large_rate = large_swap.to_f / 100_000_000
      expect(small_rate).to be > large_rate
    end
  end

  describe '.calc_lp_tokens' do
    it 'calculates initial deposit LP tokens' do
      lp = AeX402::Math.calc_lp_tokens(
        amt0: 1_000_000_000,
        amt1: 1_000_000_000,
        bal0: 0,
        bal1: 0,
        lp_supply: 0,
        amp: 100
      )

      expect(lp).to eq(1_000_000_000) # sqrt(1e9 * 1e9)
    end

    it 'calculates subsequent deposit LP tokens' do
      lp = AeX402::Math.calc_lp_tokens(
        amt0: 100_000_000,
        amt1: 100_000_000,
        bal0: 1_000_000_000,
        bal1: 1_000_000_000,
        lp_supply: 1_000_000_000,
        amp: 100
      )

      expect(lp).to be_present
      expect(lp).to be > 0
      # Should be roughly 10% of supply
      expect(lp).to be_within(10_000_000).of(100_000_000)
    end
  end

  describe '.calc_withdraw' do
    it 'calculates proportional withdrawal' do
      result = AeX402::Math.calc_withdraw(
        lp_amount: 100_000_000,
        bal0: 1_000_000_000,
        bal1: 1_000_000_000,
        lp_supply: 1_000_000_000
      )

      expect(result[:amount0]).to eq(100_000_000)
      expect(result[:amount1]).to eq(100_000_000)
    end
  end

  describe '.get_current_amp' do
    it 'returns target amp after ramp ends' do
      amp = AeX402::Math.get_current_amp(
        amp: 100,
        target_amp: 200,
        ramp_start: 1000,
        ramp_end: 2000,
        now: 3000
      )
      expect(amp).to eq(200)
    end

    it 'returns initial amp before ramp starts' do
      amp = AeX402::Math.get_current_amp(
        amp: 100,
        target_amp: 200,
        ramp_start: 1000,
        ramp_end: 2000,
        now: 500
      )
      expect(amp).to eq(100)
    end

    it 'returns interpolated amp during ramp' do
      amp = AeX402::Math.get_current_amp(
        amp: 100,
        target_amp: 200,
        ramp_start: 1000,
        ramp_end: 2000,
        now: 1500
      )
      expect(amp).to eq(150)
    end
  end

  describe '.calc_min_output' do
    it 'applies slippage correctly' do
      min = AeX402::Math.calc_min_output(1_000_000, 100) # 1% slippage
      expect(min).to eq(990_000)
    end
  end
end

RSpec.describe AeX402::InstructionBuilder do
  describe '.swap_t0_t1' do
    it 'builds correct instruction data' do
      data = AeX402::InstructionBuilder.swap_t0_t1(
        amount_in: 1_000_000,
        min_out: 990_000
      )

      expect(data.bytesize).to eq(24)
      expect(data[0, 8]).to eq(AeX402::Discriminators::SWAPT0T1)
    end
  end

  describe '.add_liquidity' do
    it 'builds correct instruction data' do
      data = AeX402::InstructionBuilder.add_liquidity(
        amount0: 1_000_000,
        amount1: 1_000_000,
        min_lp: 900_000
      )

      expect(data.bytesize).to eq(32)
      expect(data[0, 8]).to eq(AeX402::Discriminators::ADDLIQ)
    end
  end

  describe '.create_pool' do
    it 'builds correct instruction data' do
      data = AeX402::InstructionBuilder.create_pool(
        amp: 100,
        bump: 255
      )

      expect(data.bytesize).to eq(17)
      expect(data[0, 8]).to eq(AeX402::Discriminators::CREATEPOOL)
    end
  end

  describe '.stake_lp' do
    it 'builds correct instruction data' do
      data = AeX402::InstructionBuilder.stake_lp(amount: 1_000_000)

      expect(data.bytesize).to eq(16)
      expect(data[0, 8]).to eq(AeX402::Discriminators::STAKELP)
    end
  end
end

RSpec.describe AeX402::Models::Candle do
  describe '.from_bytes' do
    it 'parses candle from binary data' do
      # Create test candle data: open=1000000, high_d=5000, low_d=3000, close_d=2000, volume=100
      data = [1_000_000, 5000, 3000, 2000, 100].pack('Vvvs<v')

      candle = AeX402::Models::Candle.from_bytes(data)

      expect(candle.open).to eq(1_000_000)
      expect(candle.high_d).to eq(5000)
      expect(candle.low_d).to eq(3000)
      expect(candle.close_d).to eq(2000)
      expect(candle.volume).to eq(100)
    end
  end

  describe '#decode' do
    it 'decodes to absolute values' do
      candle = AeX402::Models::Candle.new(
        open: 1_000_000,
        high_d: 5000,
        low_d: 3000,
        close_d: 2000,
        volume: 100
      )

      decoded = candle.decode

      expect(decoded[:open]).to eq(1_000_000)
      expect(decoded[:high]).to eq(1_005_000)
      expect(decoded[:low]).to eq(997_000)
      expect(decoded[:close]).to eq(1_002_000)
    end
  end

  describe '#to_bytes' do
    it 'serializes candle to binary' do
      candle = AeX402::Models::Candle.new(
        open: 1_000_000,
        high_d: 5000,
        low_d: 3000,
        close_d: 2000,
        volume: 100
      )

      bytes = candle.to_bytes
      expect(bytes.bytesize).to eq(12)

      # Round-trip test
      parsed = AeX402::Models::Candle.from_bytes(bytes)
      expect(parsed).to eq(candle)
    end
  end
end

RSpec.describe AeX402::AccountParser do
  describe '.account_type' do
    it 'identifies pool accounts' do
      data = 'POOLSWAP' + ("\x00" * 100)
      expect(AeX402::AccountParser.account_type(data)).to eq(:pool)
    end

    it 'identifies npool accounts' do
      data = 'NPOOLSWA' + ("\x00" * 100)
      expect(AeX402::AccountParser.account_type(data)).to eq(:npool)
    end

    it 'identifies farm accounts' do
      data = 'FARMSWAP' + ("\x00" * 100)
      expect(AeX402::AccountParser.account_type(data)).to eq(:farm)
    end

    it 'returns nil for unknown discriminators' do
      data = 'UNKNOWN!' + ("\x00" * 100)
      expect(AeX402::AccountParser.account_type(data)).to be_nil
    end
  end

  describe '.parse_twap_result' do
    it 'decodes TWAP result' do
      # price=1000000, samples=24, confidence=9500
      encoded = 1_000_000 | (24 << 32) | (9500 << 48)

      result = AeX402::AccountParser.parse_twap_result(encoded)

      expect(result[:price]).to eq(1_000_000)
      expect(result[:samples]).to eq(24)
      expect(result[:confidence]).to eq(9500)
      expect(result[:price_float]).to eq(1.0)
      expect(result[:confidence_percent]).to eq(95.0)
    end
  end
end

RSpec.describe AeX402::PDA do
  describe '.base58_decode' do
    it 'decodes program ID correctly' do
      bytes = AeX402::PDA.base58_decode(AeX402::PROGRAM_ID)
      expect(bytes.bytesize).to eq(32)
    end
  end

  describe '.base58_encode' do
    it 'round-trips correctly' do
      bytes = AeX402::PDA.base58_decode(AeX402::PROGRAM_ID)
      encoded = AeX402::PDA.base58_encode(bytes)
      expect(encoded).to eq(AeX402::PROGRAM_ID)
    end
  end

  describe '.derive_pool' do
    it 'derives a pool PDA' do
      mint0 = "\x00" * 32
      mint1 = "\x01" * 32

      pda, bump = AeX402::PDA.derive_pool(mint0, mint1)

      expect(pda.bytesize).to eq(32)
      expect(bump).to be_between(0, 255)
    end
  end
end

# Custom matcher for presence
RSpec::Matchers.define :be_present do
  match do |actual|
    !actual.nil?
  end
end
