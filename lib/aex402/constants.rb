# frozen_string_literal: true

module AeX402
  # ===========================================================================
  # Program ID
  # ===========================================================================
  PROGRAM_ID = '3AMM53MsJZy2Jvf7PeHHga3bsGjWV4TSaYz29WUtcdje'

  # ===========================================================================
  # Token Programs
  # ===========================================================================
  TOKEN_PROGRAM_ID = 'TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA'
  TOKEN_2022_PROGRAM_ID = 'TokenzQdBNbLqP5VEhdkAS6EPFLC1PHnBqCXEpPxuEb'

  # ===========================================================================
  # Pool Constants
  # ===========================================================================
  MIN_AMP = 1
  MAX_AMP = 100_000
  DEFAULT_FEE_BPS = 30
  ADMIN_FEE_PCT = 50
  MIN_SWAP = 100_000
  MIN_DEPOSIT = 100_000_000
  NEWTON_ITERATIONS = 255
  RAMP_MIN_DURATION = 86_400  # 1 day in seconds
  COMMIT_DELAY = 3600         # 1 hour in seconds
  MIGRATION_FEE_BPS = 1337
  MAX_TOKENS = 8

  # ===========================================================================
  # Account Sizes
  # ===========================================================================
  POOL_SIZE = 1024
  NPOOL_SIZE = 2048

  # ===========================================================================
  # Analytics Constants
  # ===========================================================================
  BLOOM_SIZE = 128
  OHLCV_24H = 24
  OHLCV_7D = 7
  SLOTS_PER_HOUR = 9000   # ~400ms * 9000 = 1 hour
  SLOTS_PER_DAY = 216_000 # 24 hours

  # ===========================================================================
  # Instruction Discriminators (little-endian byte order)
  # ===========================================================================
  module Discriminators
    # Pool creation
    CREATEPOOL = [0xf9, 0xe3, 0xa7, 0xc8, 0xd1, 0xe4, 0xb9, 0xf2].pack('C8').freeze
    CREATEPN   = [0x1b, 0x7c, 0xc5, 0xe5, 0xbc, 0x33, 0x9c, 0x27].pack('C8').freeze
    INITT0V    = [0x9f, 0x4a, 0x3e, 0x0f, 0x0d, 0x3b, 0x8c, 0x5e].pack('C8').freeze
    INITT1V    = [0x8a, 0x5e, 0x2d, 0x3b, 0x1c, 0x9f, 0x4e, 0x7a].pack('C8').freeze
    INITLPM    = [0xf2, 0xe7, 0xb8, 0xc5, 0xa3, 0xe9, 0xd1, 0xf4].pack('C8').freeze

    # Swaps
    SWAP       = [0xc8, 0x87, 0x75, 0xe1, 0x91, 0x9e, 0xc6, 0x82].pack('C8').freeze
    SWAPT0T1   = [0x2a, 0x4e, 0xf1, 0xe0, 0xb7, 0xf2, 0x2a, 0x64].pack('C8').freeze
    SWAPT1T0   = [0xc8, 0xc4, 0x75, 0xac, 0x1b, 0x13, 0x0e, 0x3a].pack('C8').freeze
    SWAPN      = [0xf8, 0xe5, 0xd9, 0xb2, 0xc7, 0xe3, 0xa8, 0xf1].pack('C8').freeze
    MIGT0T1    = [0xd5, 0xe9, 0xb7, 0xc3, 0xa8, 0xf1, 0xe4, 0xd2].pack('C8').freeze
    MIGT1T0    = [0xb8, 0x3d, 0x39, 0x26, 0x94, 0x77, 0x88, 0x18].pack('C8').freeze

    # Liquidity
    ADDLIQ     = [0xa9, 0xe5, 0xd1, 0xb3, 0xf8, 0xc4, 0xe7, 0xa2].pack('C8').freeze
    ADDLIQ1    = [0xe6, 0x12, 0x2e, 0x3c, 0x4e, 0x8b, 0xc9, 0x51].pack('C8').freeze
    ADDLIQN    = [0xf6, 0xe4, 0xe9, 0xb1, 0xa8, 0xc2, 0xf7, 0xe3].pack('C8').freeze
    REMLIQ     = [0x02, 0xf9, 0xc5, 0x75, 0x2c, 0xbc, 0x54, 0x2e].pack('C8').freeze
    REMLIQN    = [0xb4, 0xb1, 0xe9, 0xd7, 0xc5, 0xa2, 0xe8, 0xb3].pack('C8').freeze

    # Admin
    SETPAUSE   = [0xc9, 0x6e, 0x0d, 0x7e, 0x2b, 0x76, 0x75, 0xe0].pack('C8').freeze
    UPDFEE     = [0x4a, 0x1f, 0x9d, 0x7c, 0x5b, 0x2e, 0x3a, 0x8f].pack('C8').freeze
    WDRAWFEE   = [0xf8, 0xe7, 0xb1, 0xc8, 0xa2, 0xd3, 0xe5, 0xf9].pack('C8').freeze
    COMMITAMP  = [0xc4, 0xe2, 0xb8, 0xa5, 0xf7, 0xe3, 0xd9, 0xc1].pack('C8').freeze
    RAMPAMP    = [0x6a, 0x8e, 0x2d, 0x7b, 0x3f, 0x5e, 0x1c, 0x9a].pack('C8').freeze
    STOPRAMP   = [0x53, 0x10, 0xa2, 0x15, 0xbb, 0x27, 0x94, 0x3c].pack('C8').freeze
    INITAUTH   = [0xf4, 0xf8, 0xe1, 0xb3, 0xc9, 0xa7, 0xe2, 0xf5].pack('C8').freeze
    COMPLAUTH  = [0xf5, 0xe1, 0xe9, 0xb7, 0xa4, 0xd2, 0xe8, 0xf6].pack('C8').freeze
    CANCELAUTH = [0xf6, 0xe8, 0xb2, 0xd5, 0xc1, 0xa9, 0xe3, 0xf7].pack('C8').freeze

    # Farming
    CREATEFARM = [0x5c, 0x5d, 0x1a, 0x2f, 0x8e, 0x0c, 0x7b, 0x6d].pack('C8').freeze
    STAKELP    = [0xf7, 0xe2, 0xb9, 0xb3, 0xa7, 0xe1, 0xd4, 0xf8].pack('C8').freeze
    UNSTAKELP  = [0xbc, 0xf8, 0x34, 0x4e, 0x65, 0xbf, 0x66, 0x41].pack('C8').freeze
    CLAIMFARM  = [0x9b, 0xec, 0xd6, 0xe0, 0xb7, 0x62, 0x75, 0x07].pack('C8').freeze
    LOCKLP     = [0xec, 0x8c, 0x02, 0x5f, 0x01, 0x83, 0xfb, 0xfe].pack('C8').freeze
    CLAIMULP   = [0x1e, 0x8b, 0xe8, 0x5c, 0xf4, 0x93, 0x85, 0xca].pack('C8').freeze

    # Lottery
    CREATELOT  = [0x3c, 0x79, 0x72, 0x65, 0x74, 0x74, 0x6f, 0x6c].pack('C8').freeze
    ENTERLOT   = [0xfc, 0x48, 0xef, 0x4e, 0x3a, 0x38, 0x95, 0xe7].pack('C8').freeze
    DRAWLOT    = [0x11, 0xbc, 0x7c, 0x4d, 0x5a, 0x22, 0x61, 0x13].pack('C8').freeze
    CLAIMLOT   = [0xf4, 0x3c, 0x9f, 0x15, 0x3f, 0x5e, 0x7b, 0x7e].pack('C8').freeze

    # Registry
    INITREG    = [0x18, 0x07, 0x60, 0xf5, 0xd4, 0xc3, 0xb2, 0xa1].pack('C8').freeze
    REGPOOL    = [0x29, 0x18, 0x07, 0xf6, 0xe5, 0xd4, 0xc3, 0xb2].pack('C8').freeze
    UNREGPOOL  = [0x30, 0x29, 0x18, 0x07, 0xf6, 0xe5, 0xd4, 0xc3].pack('C8').freeze

    # Oracle
    GETTWAP    = [0x01, 0x74, 0x65, 0x67, 0x61, 0x70, 0x77, 0x74].pack('C8').freeze

    # Circuit Breaker
    SETCB      = [0x01, 0xcb, 0x01, 0xcb, 0x01, 0xcb, 0x01, 0xcb].pack('C8').freeze
    RESETCB    = [0x02, 0xcb, 0x02, 0xcb, 0x02, 0xcb, 0x02, 0xcb].pack('C8').freeze

    # Rate Limiting
    SETRL      = [0x6c, 0x72, 0x01, 0x6c, 0x72, 0x01, 0x6c, 0x72].pack('C8').freeze

    # Oracle Config
    SETORACLE  = [0x04, 0x03, 0x02, 0x01, 0x6c, 0x63, 0x72, 0x6f].pack('C8').freeze

    # Governance
    GOVPROP    = [0x00, 0x70, 0x6f, 0x72, 0x70, 0x76, 0x6f, 0x67].pack('C8').freeze
    GOVVOTE    = [0x00, 0x65, 0x74, 0x6f, 0x76, 0x76, 0x6f, 0x67].pack('C8').freeze
    GOVEXEC    = [0x63, 0x65, 0x78, 0x65, 0x76, 0x6f, 0x67, 0x00].pack('C8').freeze
    GOVCNCL    = [0x6c, 0x63, 0x6e, 0x63, 0x76, 0x6f, 0x67, 0x00].pack('C8').freeze

    # Orderbook
    INITBOOK   = [0x6b, 0x6f, 0x6f, 0x62, 0x74, 0x69, 0x6e, 0x69].pack('C8').freeze
    PLACEORD   = [0x64, 0x72, 0x6f, 0x65, 0x63, 0x61, 0x6c, 0x70].pack('C8').freeze
    CANCELORD  = [0x72, 0x6f, 0x6c, 0x65, 0x63, 0x6e, 0x61, 0x63].pack('C8').freeze
    FILLORD    = [0x65, 0x64, 0x72, 0x6f, 0x6c, 0x6c, 0x69, 0x66].pack('C8').freeze

    # Concentrated Liquidity
    INITCLPL   = [0x01, 0x01, 0x6c, 0x6f, 0x6f, 0x70, 0x6c, 0x63].pack('C8').freeze
    CLMINT     = [0x01, 0x01, 0x74, 0x6e, 0x69, 0x6d, 0x6c, 0x63].pack('C8').freeze
    CLBURN     = [0x01, 0x01, 0x6e, 0x72, 0x75, 0x62, 0x6c, 0x63].pack('C8').freeze
    CLCOLLECT  = [0x63, 0x65, 0x6c, 0x6c, 0x6f, 0x63, 0x6c, 0x63].pack('C8').freeze
    CLSWAP     = [0x01, 0x01, 0x70, 0x61, 0x77, 0x73, 0x6c, 0x63].pack('C8').freeze

    # Flash Loans
    FLASHLOAN  = [0x61, 0x6f, 0x6c, 0x68, 0x73, 0x61, 0x6c, 0x66].pack('C8').freeze
    FLASHREPY  = [0x70, 0x65, 0x72, 0x68, 0x73, 0x61, 0x6c, 0x66].pack('C8').freeze

    # Multi-hop
    MULTIHOP   = [0x70, 0x6f, 0x68, 0x69, 0x74, 0x6c, 0x75, 0x6d].pack('C8').freeze

    # ML Brain
    INITML     = [0x72, 0x62, 0x6c, 0x6d, 0x74, 0x69, 0x6e, 0x69].pack('C8').freeze
    CFGML      = [0x61, 0x72, 0x62, 0x6c, 0x6d, 0x67, 0x66, 0x63].pack('C8').freeze
    TRAINML    = [0x00, 0x6c, 0x6d, 0x6e, 0x69, 0x61, 0x72, 0x74].pack('C8').freeze
    APPLYML    = [0x00, 0x6c, 0x6d, 0x79, 0x6c, 0x70, 0x70, 0x61].pack('C8').freeze
    LOGML      = [0x61, 0x74, 0x73, 0x6c, 0x6d, 0x67, 0x6f, 0x6c].pack('C8').freeze

    # Transfer Hook
    TH_EXEC    = [0x69, 0x25, 0x65, 0xc5, 0x4b, 0xfb, 0x66, 0x1a].pack('C8').freeze
    TH_INIT    = [0x2b, 0x22, 0x0d, 0x31, 0xa7, 0x58, 0xeb, 0xeb].pack('C8').freeze
  end

  # ===========================================================================
  # Account Discriminators (8-byte ASCII strings)
  # ===========================================================================
  module AccountDiscriminators
    POOL       = 'POOLSWAP'.freeze
    NPOOL      = 'NPOOLSWA'.freeze
    FARM       = 'FARMSWAP'.freeze
    UFARM      = 'UFARMSWA'.freeze
    LOTTERY    = 'LOTTERY!'.freeze
    LOTENTRY   = 'LOTENTRY'.freeze
    REGISTRY   = 'REGISTRY'.freeze
    MLBRAIN    = 'MLBRAIN!'.freeze
    CLPOOL     = 'CLPOOL!!'.freeze
    CLPOS      = 'CLPOSIT!'.freeze
    BOOK       = 'ORDERBOK'.freeze
    AIFEE      = 'AIFEE!!!'.freeze
    THMETA     = 'THMETA!!'.freeze
    GOVPROP    = 'GOVPROP!'.freeze
    GOVVOTE    = 'GOVVOTE!'.freeze
  end

  # ===========================================================================
  # Error Codes - matches C error definitions
  # ===========================================================================
  module ErrorCodes
    PAUSED               = 6000
    INVALID_AMP          = 6001
    MATH_OVERFLOW        = 6002
    ZERO_AMOUNT          = 6003
    SLIPPAGE_EXCEEDED    = 6004
    INVALID_INVARIANT    = 6005
    INSUFFICIENT_LIQ     = 6006
    VAULT_MISMATCH       = 6007
    EXPIRED              = 6008
    ALREADY_INITIALIZED  = 6009
    UNAUTHORIZED         = 6010
    RAMP_CONSTRAINT      = 6011
    LOCKED               = 6012
    FARMING_ERROR        = 6013
    INVALID_OWNER        = 6014
    INVALID_DISC         = 6015
    CPI_FAILED           = 6016
    FULL                 = 6017
    CIRCUIT_BREAKER      = 6018
    ORACLE_ERROR         = 6019
    RATE_LIMIT           = 6020
    GOVERNANCE_ERROR     = 6021
    ORDER_ERROR          = 6022
    TICK_ERROR           = 6023
    RANGE_ERROR          = 6024
    FLASH_ERROR          = 6025
    COOLDOWN             = 6026
    MEV_PROTECTION       = 6027
    STALE_DATA           = 6028
    BIAS_ERROR           = 6029
    DURATION_ERROR       = 6030

    MESSAGES = {
      PAUSED => 'Pool is paused',
      INVALID_AMP => 'Invalid amplification coefficient',
      MATH_OVERFLOW => 'Math overflow',
      ZERO_AMOUNT => 'Zero amount',
      SLIPPAGE_EXCEEDED => 'Slippage exceeded',
      INVALID_INVARIANT => 'Invalid invariant or PDA mismatch',
      INSUFFICIENT_LIQ => 'Insufficient liquidity',
      VAULT_MISMATCH => 'Vault mismatch',
      EXPIRED => 'Expired or ended',
      ALREADY_INITIALIZED => 'Already initialized',
      UNAUTHORIZED => 'Unauthorized',
      RAMP_CONSTRAINT => 'Ramp constraint violated',
      LOCKED => 'Tokens are locked',
      FARMING_ERROR => 'Farming error',
      INVALID_OWNER => 'Invalid account owner',
      INVALID_DISC => 'Invalid account discriminator',
      CPI_FAILED => 'CPI call failed',
      FULL => 'Orderbook/registry is full',
      CIRCUIT_BREAKER => 'Circuit breaker triggered',
      ORACLE_ERROR => 'Oracle price validation failed',
      RATE_LIMIT => 'Rate limit exceeded',
      GOVERNANCE_ERROR => 'Governance error',
      ORDER_ERROR => 'Orderbook error',
      TICK_ERROR => 'Invalid tick',
      RANGE_ERROR => 'Invalid price range',
      FLASH_ERROR => 'Flash loan error',
      COOLDOWN => 'Cooldown period not elapsed',
      MEV_PROTECTION => 'MEV protection triggered',
      STALE_DATA => 'Stale data',
      BIAS_ERROR => 'ML bias error',
      DURATION_ERROR => 'Invalid duration'
    }.freeze
  end

  # ===========================================================================
  # TWAP Windows
  # ===========================================================================
  module TwapWindow
    HOUR_1  = 0
    HOUR_4  = 1
    HOUR_24 = 2
    DAY_7   = 3
  end

  # ===========================================================================
  # Circuit Breaker Constants
  # ===========================================================================
  CB_PRICE_DEV_BPS = 1000       # 10% price deviation triggers
  CB_VOLUME_MULT = 10           # Volume > 10x avg triggers
  CB_COOLDOWN_SLOTS = 9000      # ~1 hour cooldown
  CB_AUTO_RESUME_SLOTS = 54_000 # 6 hour auto-resume

  # ===========================================================================
  # Rate Limiting Constants
  # ===========================================================================
  RL_SLOTS_PER_EPOCH = 750      # ~5 minute epochs

  # ===========================================================================
  # Governance Constants
  # ===========================================================================
  GOV_VOTE_SLOTS = 518_400      # ~3 days voting
  GOV_TIMELOCK_SLOTS = 172_800  # ~1 day execution delay
  GOV_QUORUM_BPS = 1000         # 10% of LP supply must vote
  GOV_THRESHOLD_BPS = 5000      # 50%+ of votes to pass

  # ===========================================================================
  # ML Brain Constants
  # ===========================================================================
  ML_GAMMA = 0.9      # Discount factor
  ML_ALPHA = 0.1      # Learning rate
  ML_EPSILON = 0.1    # Exploration rate
  ML_NUM_STATES = 27  # 3^3 states
  ML_NUM_ACTIONS = 9  # 9 possible actions
end
